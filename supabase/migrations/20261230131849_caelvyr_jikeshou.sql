-- Jikeshou supplies calendar boundaries, not a 720-hour receipt.
-- A purchase link is only an intent. Never infer settlement from its creation.
set local lock_timeout = '3s';

create table nova_copilot_private.jikeshou_orders (
    request_id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users(id) on delete cascade,
    tier text not null check (tier in ('plus','pro')),
    product_id text not null check (length(product_id) between 1 and 128),
    sku text not null check (length(sku) between 1 and 64),
    price_fen integer not null check (price_fen = case tier when 'plus' then 100 else 1000 end),
    created_at timestamptz not null default clock_timestamp(),
    link_until timestamptz not null default clock_timestamp() + interval '30 minutes',
    access_confirmed_at timestamptz
);
create index jikeshou_orders_account on nova_copilot_private.jikeshou_orders(user_id, created_at desc);
create table nova_copilot_private.jikeshou_rate (
    user_id uuid primary key references auth.users(id) on delete cascade,
    window_start timestamptz not null,
    hits integer not null
);
alter table nova_copilot_private.jikeshou_rate enable row level security;
revoke all on nova_copilot_private.jikeshou_rate from public, anon, authenticated, service_role;

create table nova_copilot_private.jikeshou_access (
    user_id uuid not null references auth.users(id) on delete cascade,
    tier text not null check (tier in ('plus','pro')),
    product_id text not null,
    checked_at timestamptz not null,
    decision text not null check (decision in ('ALLOW','DENY','PURCHASE_REQUIRED')),
    starts_at timestamptz,
    ends_at timestamptz,
    primary key(user_id,tier),
    check (case when decision='ALLOW' then starts_at is not null and ends_at is not null and starts_at < ends_at
                else starts_at is null and ends_at is null end)
);
alter table nova_copilot_private.jikeshou_orders enable row level security;
alter table nova_copilot_private.jikeshou_access enable row level security;
revoke all on nova_copilot_private.jikeshou_orders, nova_copilot_private.jikeshou_access from public, anon, authenticated, service_role;

create or replace function nova_copilot_private.caelvyr_plan_limits(
    p_user uuid, p_now timestamptz, p_owner boolean, p_base_5h bigint, p_base_7d bigint
) returns table(plan text, expires_at timestamptz, limit_5h bigint, limit_7d bigint)
language sql stable set search_path = '' as $$
    with paid as (
        select purchase.plan as tier, max(purchase.expires_at) as ends_at
          from nova_copilot_private.caelvyr_plan_purchases purchase
         where purchase.user_id = p_user and purchase.expires_at > p_now
         group by purchase.plan having min(purchase.starts_at) <= p_now
        union all
        select j.tier, j.ends_at from nova_copilot_private.jikeshou_access j
         where j.user_id = p_user and j.decision='ALLOW' and j.starts_at <= p_now and p_now < j.ends_at
    ), active as (
        select case when p_owner then 'owner' else coalesce(p.tier,'free') end as tier,
               case when not p_owner then p.ends_at end as ends_at
          from (values(1)) as seed(i)
          left join (select * from paid order by (tier='pro') desc, ends_at desc limit 1) p on true
    )
    select tier, ends_at,
           case tier when 'free' then p_base_5h when 'plus' then p_base_5h * 2 end,
           case tier when 'free' then p_base_7d when 'plus' then p_base_7d * 2 when 'pro' then p_base_7d * 10 end
      from active
$$;

-- A single narrow service operation locks an account only during the DB work,
-- never during a call to Alipay. Capture the time before each remote consult.
create function nova_copilot_private.jikeshou(p_user uuid, p_action text, p_data jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
    t timestamptz := clock_timestamp();
    tier_name text := p_data->>'tier';
    product text := p_data->>'product';
    checked timestamptz;
    o nova_copilot_private.jikeshou_orders%rowtype;
    j nova_copilot_private.jikeshou_access%rowtype;
    current_plan record;
    owner_account boolean;
    account_email text;
    history jsonb;
    requests integer;
begin
    select lower(btrim(email)) into account_email from auth.users
     where id = p_user and not is_anonymous and deleted_at is null and email_confirmed_at is not null for update;
    if not found then raise exception 'Permanent verified account required'; end if;
    select exists(select 1 from nova_copilot_private.nova_copilot_owner_profiles where user_id=p_user)
        or exists(select 1 from nova_copilot_private.nova_copilot_owners where email=account_email) into owner_account;

    if p_action='visit' then
        insert into nova_copilot_private.jikeshou_rate as r values(p_user,t,1)
        on conflict (user_id) do update set
          window_start=case when r.window_start <= t-interval '1 minute' then t else r.window_start end,
          hits=case when r.window_start <= t-interval '1 minute' then 1 else r.hits+1 end
        returning hits into requests;
        if requests > 20 then return jsonb_build_object('limited',true); end if;
    elsif p_action='sync' then
        checked := (p_data->>'checked')::timestamptz;
        if checked is null or checked > t or checked < t - interval '1 minute' then raise exception 'Stale consult'; end if;
        insert into nova_copilot_private.jikeshou_access as a
            (user_id,tier,product_id,checked_at,decision,starts_at,ends_at)
        values (p_user,tier_name,product,checked,p_data->>'decision',
            (p_data->>'start')::timestamptz,(p_data->>'end')::timestamptz)
        on conflict (user_id,tier) do update set
            product_id=excluded.product_id, checked_at=excluded.checked_at, decision=excluded.decision,
            starts_at=excluded.starts_at, ends_at=excluded.ends_at
        where a.checked_at < excluded.checked_at;
        if found and p_data->>'decision'='ALLOW' then
            update nova_copilot_private.jikeshou_orders set access_confirmed_at=t
             where request_id=(select request_id from nova_copilot_private.jikeshou_orders
              where user_id=p_user and product_id=product and tier=tier_name and created_at <= checked
              and link_until >= (p_data->>'start')::timestamptz order by created_at desc limit 1)
              and access_confirmed_at is null;
        end if;
    elsif p_action='link' then
        update nova_copilot_private.jikeshou_orders set link_until=(p_data->>'until')::timestamptz
         where user_id=p_user and request_id=(p_data->>'id')::uuid and access_confirmed_at is null;
        if not found then raise exception 'Checkout no longer pending'; end if;
        return '{}'::jsonb;
    elsif p_action not in ('state','history','begin') then
        raise exception 'Invalid billing action';
    end if;

    select * into current_plan from nova_copilot_private.caelvyr_plan_limits(p_user,t,owner_account,1,1);
    select * into j from nova_copilot_private.jikeshou_access where user_id=p_user and tier=current_plan.plan
      and decision='ALLOW' and starts_at <= t and t < ends_at;
    select * into o from nova_copilot_private.jikeshou_orders
      where user_id=p_user and access_confirmed_at is null and link_until > t order by created_at desc limit 1;
    if p_action='begin' then
        if current_plan.plan <> 'free' then return jsonb_build_object('conflict',true); end if;
        if o.request_id is not null then
            if o.tier is distinct from tier_name or o.product_id is distinct from product or o.sku is distinct from (p_data->>'sku')
            then return jsonb_build_object('conflict',true); end if;
        else
            insert into nova_copilot_private.jikeshou_orders(user_id,tier,product_id,sku,price_fen)
            values(p_user,tier_name,product,p_data->>'sku',(p_data->>'fen')::integer) returning * into o;
        end if;
        return jsonb_build_object('id',o.request_id,'product',o.product_id,'sku',o.sku);
    end if;
    if p_action='history' then
        select coalesce(jsonb_agg(row_to_json(h)),'[]'::jsonb) into history from (
          select request_id as id, tier, created_at, case when access_confirmed_at is not null then 'Access verified'
            when link_until > t then 'Awaiting confirmation' else 'Link expired' end as status
          from nova_copilot_private.jikeshou_orders where user_id=p_user order by created_at desc limit 5
        ) h;
    end if;
    return jsonb_build_object('plan',current_plan.plan,'expires',current_plan.expires_at,
        'product',j.product_id,'pending',o.tier,'checked',t,'orders',history);
end;
$$;
revoke all on function nova_copilot_private.jikeshou(uuid,text,jsonb) from public, anon, authenticated;
-- Bind the private function at definition time without granting schema-wide usage.
grant execute on function nova_copilot_private.jikeshou(uuid,text,jsonb) to service_role;
create function public.caelvyr_jikeshou(p_user uuid,p_action text,p_data jsonb)
returns jsonb language sql security invoker set search_path = ''
begin atomic
    select nova_copilot_private.jikeshou(p_user,p_action,p_data);
end;
revoke all on function public.caelvyr_jikeshou(uuid,text,jsonb) from public, anon, authenticated;
grant execute on function public.caelvyr_jikeshou(uuid,text,jsonb) to service_role;
