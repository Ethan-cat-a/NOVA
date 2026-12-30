-- Entitlements are granted only by the trusted payment backend. No client
-- credentials, order information or payment verification live in the app.
set local lock_timeout = '3s';
create table nova_copilot_private.caelvyr_plan_purchases (
    provider text not null check (provider ~ '^[a-z0-9_-]{1,48}$'),
    payment_id text not null check (length(payment_id) between 1 and 200 and btrim(payment_id) <> ''),
    user_id uuid references auth.users(id) on delete set null,
    plan text not null check (plan in ('plus','pro')),
    amount_fen integer not null check (amount_fen = case plan when 'plus' then 100 else 1000 end),
    starts_at timestamptz not null,
    expires_at timestamptz not null check (expires_at = starts_at + interval '720 hours'),
    primary key (provider, payment_id)
);
create index caelvyr_plan_expiry on nova_copilot_private.caelvyr_plan_purchases (user_id, expires_at desc);
alter table nova_copilot_private.caelvyr_plan_purchases enable row level security;
revoke all on nova_copilot_private.caelvyr_plan_purchases from public, anon, authenticated, service_role;

-- Only a provider adapter that has already authenticated the payment, verified
-- its settled state and matched the server-created order may call this RPC.
create function public.caelvyr_apply_paid_order(
    p_user_id uuid, p_provider text, p_payment_id text, p_plan text,
    p_amount_fen integer, p_currency text
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
    v_last nova_copilot_private.caelvyr_plan_purchases%rowtype;
    v_start timestamptz;
begin
    if p_currency is distinct from 'CNY' or p_plan is null or p_plan not in ('plus','pro')
       or p_amount_fen is distinct from (case p_plan when 'plus' then 100 else 1000 end)
       or p_provider is null or p_provider !~ '^[a-z0-9_-]{1,48}$'
       or p_payment_id is null or length(p_payment_id) not between 1 and 200
       or p_payment_id <> btrim(p_payment_id) then
        raise exception 'Invalid paid order';
    end if;

    -- Serialize renewals per account. A purchase must survive sign-out.
    perform 1 from auth.users where id = p_user_id and not is_anonymous and deleted_at is null for update;
    if not found then raise exception 'A permanent account is required'; end if;
    select * into v_last from nova_copilot_private.caelvyr_plan_purchases
     where provider = p_provider and payment_id = p_payment_id;
    if found then
        if v_last.user_id is distinct from p_user_id or v_last.plan <> p_plan then
            raise exception 'Payment already bound to another order';
        end if;
        return jsonb_build_object('applied',false,'plan',v_last.plan,'expires_at',v_last.expires_at);
    end if;

    v_start := clock_timestamp();
    select * into v_last from nova_copilot_private.caelvyr_plan_purchases
     where user_id = p_user_id and expires_at > v_start order by expires_at desc limit 1;
    if found then
        if v_last.plan <> p_plan then raise exception 'Wait for the current plan to expire before switching'; end if;
        v_start := v_last.expires_at;
    end if;
    insert into nova_copilot_private.caelvyr_plan_purchases
        (provider,payment_id,user_id,plan,amount_fen,starts_at,expires_at)
    values (p_provider,p_payment_id,p_user_id,p_plan,p_amount_fen,v_start,v_start + interval '720 hours');
    return jsonb_build_object('applied',true,'plan',p_plan,'expires_at',v_start + interval '720 hours');
end;
$$;
revoke all on function public.caelvyr_apply_paid_order(uuid,text,text,text,integer,text) from public, anon, authenticated;
grant execute on function public.caelvyr_apply_paid_order(uuid,text,text,text,integer,text) to service_role;

-- Keep the two existing ledgers' Free allowances unchanged. Paid multipliers
-- apply to each ledger's units. A NULL five-hour allowance means uncapped.
create function nova_copilot_private.caelvyr_plan_limits(
    p_user uuid, p_now timestamptz, p_owner boolean, p_base_5h bigint, p_base_7d bigint
) returns table(plan text, expires_at timestamptz, limit_5h bigint, limit_7d bigint)
language sql stable set search_path = '' as $$
    with active as (
        select case when p_owner then 'owner' else coalesce(p.plan,'free') end as tier,
               case when not p_owner then p.ends_at end as ends_at
          from (values(1)) as seed(i)
          left join lateral (
            select purchase.plan, max(purchase.expires_at) as ends_at
              from nova_copilot_private.caelvyr_plan_purchases purchase
             where purchase.user_id = p_user and purchase.expires_at > p_now
             group by purchase.plan having min(purchase.starts_at) <= p_now
             order by ends_at desc limit 1
          ) p on true
    )
    select tier, ends_at,
           case tier when 'free' then p_base_5h when 'plus' then p_base_5h * 2 end,
           case tier when 'free' then p_base_7d when 'plus' then p_base_7d * 2 when 'pro' then p_base_7d * 10 end
      from active
$$;
revoke all on function nova_copilot_private.caelvyr_plan_limits(uuid,timestamptz,boolean,bigint,bigint) from public, anon, authenticated;

CREATE OR REPLACE FUNCTION public.nova_copilot_authorize_chat(p_request_id uuid, p_model_id text, p_estimated_tokens integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
    v_plan record;
    v_user_id uuid := auth.uid();
    v_email text := lower(btrim(coalesce(auth.jwt() ->> 'email', '')));
    v_now timestamptz := clock_timestamp();
    v_today date := (clock_timestamp() at time zone 'UTC')::date;
    v_is_owner boolean;
    v_multiplier numeric(4,2);
    v_reserved_tokens integer;
    v_five_hour_used bigint := 0;
    v_week_used bigint := 0;
    v_five_hour_oldest timestamptz;
    v_week_oldest timestamptz;
    v_minute_limit integer;
    v_usage nova_copilot_private.nova_copilot_usage%rowtype;
    v_retry_seconds integer;
    v_existing_status text;
    v_existing_user uuid;
    v_existing_created_at timestamptz;
begin
    if v_user_id is null or p_request_id is null or coalesce(p_model_id, '') = ''
       or length(p_model_id) > 160
       or p_estimated_tokens is null
       or p_estimated_tokens < 0
       or p_estimated_tokens > 250000 then
        return jsonb_build_object('allowed', false, 'reason', 'unauthorized');
    end if;

    select exists (
        select 1
        from nova_copilot_private.nova_copilot_owner_profiles as profile
        where profile.user_id = v_user_id
    ) or (
        v_email <> '' and exists (
            select 1
            from nova_copilot_private.nova_copilot_owners as owner
            where owner.email = v_email
        )
    ) into v_is_owner;
    select * into v_plan from nova_copilot_private.caelvyr_plan_limits(v_user_id, v_now, v_is_owner, 120000, 600000);

    -- Keep mode/model weights on the server; unknown models use the conservative 2x rate.
    v_multiplier := case p_model_id
        when 'caelvyr/rapid' then 1.00
        when 'nvidia/nemotron-3.5-lightning:free' then 1.00
        when 'caelvyr/precision' then 1.50
        when 'nvidia/nemotron-3-ultra-550b-a55b:free' then 1.50
        when 'cohere/north-mini-code:free' then 1.25
        when 'google/gemma-4-26b-a4b-it:free' then 1.50
        when 'caelvyr/agent' then 2.00
        else 2.00
    end;
    v_reserved_tokens := greatest(1, ceil(p_estimated_tokens * v_multiplier)::integer);
    v_minute_limit := case when v_is_owner then 30 else 10 end;

    insert into nova_copilot_private.nova_copilot_usage(
        user_id, usage_date, daily_count, minute_window_started_at, minute_count
    ) values (v_user_id, v_today, 0, v_now, 0)
    on conflict (user_id) do nothing;

    -- Serialize reservations per profile so parallel requests cannot exceed a window cap.
    select usage.* into v_usage
      from nova_copilot_private.nova_copilot_usage as usage
     where usage.user_id = v_user_id
     for update;

    select event.status, event.user_id, event.created_at
      into v_existing_status, v_existing_user, v_existing_created_at
      from nova_copilot_private.caelvyr_usage_events as event
     where event.request_id = p_request_id
     for update;
    if found then
        if v_existing_user <> v_user_id then
            return jsonb_build_object('allowed', false, 'reason', 'unauthorized');
        end if;
        if v_existing_status = 'reserved' then
            if v_existing_created_at >= v_now - interval '10 minutes' then
                return jsonb_build_object('allowed', true, 'is_owner', v_is_owner, 'plan', v_plan.plan, 'plan_expires_at', v_plan.expires_at, 'request_id', p_request_id);
            end if;
            update nova_copilot_private.caelvyr_usage_events as event
               set status = 'refunded', reserved_tokens = 0, weighted_tokens = 0, updated_at = v_now
             where event.request_id = p_request_id
               and event.user_id = v_user_id
               and event.status = 'reserved';
            return jsonb_build_object('allowed', false, 'reason', 'duplicate_request');
        end if;
        return jsonb_build_object('allowed', false, 'reason', 'duplicate_request');
    end if;

    -- Reclaim abandoned reservations after the request timeout plus a safety margin.
    update nova_copilot_private.caelvyr_usage_events as event
       set status = 'refunded', reserved_tokens = 0, weighted_tokens = 0, updated_at = v_now
     where event.user_id = v_user_id
       and event.status = 'reserved'
       and event.created_at < v_now - interval '10 minutes';

    -- Keep private usage history bounded to the active weekly window plus a short margin.
    delete from nova_copilot_private.caelvyr_usage_events as event
     where event.user_id = v_user_id
       and event.created_at < v_now - interval '8 days'
       and event.status in ('completed', 'refunded');

    if v_now >= v_usage.minute_window_started_at + interval '1 minute' then
        v_usage.minute_window_started_at := v_now;
        v_usage.minute_count := 0;
    end if;

    if v_usage.minute_count >= v_minute_limit then
        v_retry_seconds := greatest(1, ceil(extract(epoch from
            (v_usage.minute_window_started_at + interval '1 minute' - v_now)
        ))::integer);
        update nova_copilot_private.nova_copilot_usage as usage
           set minute_window_started_at = v_usage.minute_window_started_at,
               minute_count = v_usage.minute_count,
               updated_at = v_now
         where usage.user_id = v_user_id;
        return jsonb_build_object(
            'allowed', false,
            'reason', 'rate_limit',
            'is_owner', v_is_owner, 'plan', v_plan.plan, 'plan_expires_at', v_plan.expires_at,
            'retry_after_seconds', v_retry_seconds
        );
    end if;

    select
        coalesce(sum(case when event.status = 'reserved' then event.reserved_tokens else event.weighted_tokens end)
            filter (where event.created_at >= v_now - interval '5 hours'), 0),
        coalesce(sum(case when event.status = 'reserved' then event.reserved_tokens else event.weighted_tokens end)
            filter (where event.created_at >= v_now - interval '7 days'), 0),
        min(event.created_at) filter (where event.created_at >= v_now - interval '5 hours'),
        min(event.created_at) filter (where event.created_at >= v_now - interval '7 days')
      into v_five_hour_used, v_week_used, v_five_hour_oldest, v_week_oldest
      from nova_copilot_private.caelvyr_usage_events as event
     where event.user_id = v_user_id
       and event.owner_at_request = false
       and event.status in ('reserved', 'completed');

    if v_plan.limit_5h is not null and v_five_hour_used + v_reserved_tokens > v_plan.limit_5h then
        update nova_copilot_private.nova_copilot_usage as usage
           set minute_window_started_at = v_usage.minute_window_started_at,
               minute_count = v_usage.minute_count,
               updated_at = v_now
         where usage.user_id = v_user_id;
        v_retry_seconds := greatest(1, ceil(extract(epoch from
            (coalesce(v_five_hour_oldest + interval '5 hours', v_now + interval '5 hours') - v_now)
        ))::integer);
        return jsonb_build_object(
            'allowed', false,
            'reason', 'five_hour_limit',
            'is_owner', false,
            'retry_after_seconds', v_retry_seconds
        );
    end if;

    if not v_is_owner and v_week_used + v_reserved_tokens > v_plan.limit_7d then
        update nova_copilot_private.nova_copilot_usage as usage
           set minute_window_started_at = v_usage.minute_window_started_at,
               minute_count = v_usage.minute_count,
               updated_at = v_now
         where usage.user_id = v_user_id;
        v_retry_seconds := greatest(1, ceil(extract(epoch from
            (coalesce(v_week_oldest + interval '7 days', v_now + interval '7 days') - v_now)
        ))::integer);
        return jsonb_build_object(
            'allowed', false,
            'reason', 'weekly_limit',
            'is_owner', false,
            'retry_after_seconds', v_retry_seconds
        );
    end if;

    v_usage.minute_count := v_usage.minute_count + 1;
    update nova_copilot_private.nova_copilot_usage as usage
       set minute_window_started_at = v_usage.minute_window_started_at,
           minute_count = v_usage.minute_count,
           updated_at = v_now
     where usage.user_id = v_user_id;

    insert into nova_copilot_private.caelvyr_usage_events(
        request_id, user_id, model_id, model_multiplier, reserved_tokens, status, owner_at_request, created_at, updated_at
    ) values (
        p_request_id, v_user_id, p_model_id, v_multiplier,
        case when v_is_owner then 0 else v_reserved_tokens end,
        'reserved', v_is_owner, v_now, v_now
    );

    return jsonb_build_object(
        'allowed', true,
        'is_owner', v_is_owner, 'plan', v_plan.plan, 'plan_expires_at', v_plan.expires_at,
        'request_id', p_request_id,
        'retry_after_seconds', 0
    );
end;
$function$;

CREATE OR REPLACE FUNCTION public.nova_copilot_credit_status()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
    v_plan record;
    v_user_id uuid := auth.uid();
    v_email text := lower(btrim(coalesce(auth.jwt() ->> 'email', '')));
    v_now timestamptz := clock_timestamp();
    v_is_owner boolean;
    v_five_hour_used bigint := 0;
    v_week_used bigint := 0;
    v_five_hour_resets_at timestamptz;
    v_week_resets_at timestamptz;
begin
    if v_user_id is null then
        return jsonb_build_object(
            'is_owner', false,
            'five_hour_percent', 0,
            'weekly_percent', 0,
            'five_hour_resets_at', null,
            'weekly_resets_at', null
        );
    end if;

    select exists (
        select 1
        from nova_copilot_private.nova_copilot_owner_profiles as profile
        where profile.user_id = v_user_id
    ) or (
        v_email <> '' and exists (
            select 1
            from nova_copilot_private.nova_copilot_owners as owner
            where owner.email = v_email
        )
    ) into v_is_owner;
    select * into v_plan from nova_copilot_private.caelvyr_plan_limits(v_user_id, v_now, v_is_owner, 120000, 600000);

    if v_is_owner then
        return jsonb_build_object(
            'is_owner', true, 'plan', 'owner',
            'five_hour_percent', 0,
            'weekly_percent', 0,
            'five_hour_resets_at', null,
            'weekly_resets_at', null
        );
    end if;

    select
        coalesce(sum(case
            when event.created_at >= v_now - interval '5 hours'
            then case when event.status = 'reserved' then event.reserved_tokens else event.weighted_tokens end
            else 0
        end), 0),
        coalesce(sum(case
            when event.created_at >= v_now - interval '7 days'
            then case when event.status = 'reserved' then event.reserved_tokens else event.weighted_tokens end
            else 0
        end), 0),
        min(event.created_at + interval '5 hours') filter (
            where event.created_at >= v_now - interval '5 hours'
        ),
        min(event.created_at + interval '7 days') filter (
            where event.created_at >= v_now - interval '7 days'
        )
      into v_five_hour_used, v_week_used, v_five_hour_resets_at, v_week_resets_at
      from nova_copilot_private.caelvyr_usage_events as event
     where event.user_id = v_user_id
       and event.owner_at_request = false
       and event.status in ('reserved', 'completed')
       and (event.status <> 'reserved' or event.created_at >= v_now - interval '10 minutes');

    return jsonb_build_object(
        'is_owner', false, 'plan', v_plan.plan, 'plan_expires_at', v_plan.expires_at,
        'five_hour_percent', case when v_plan.limit_5h is null then 0 else least(100, ceil(v_five_hour_used * 100.0 / v_plan.limit_5h)::integer) end,
        'weekly_percent', least(100, ceil(v_week_used * 100.0 / v_plan.limit_7d)::integer),
        'five_hour_resets_at', case when v_plan.limit_5h is not null then v_five_hour_resets_at end,
        'weekly_resets_at', v_week_resets_at
    );
end;
$function$;

revoke all on function public.nova_copilot_credit_status(), public.nova_copilot_authorize_chat(uuid,text,integer) from public, anon;
grant execute on function public.nova_copilot_credit_status(), public.nova_copilot_authorize_chat(uuid,text,integer) to authenticated;

-- The current Mac/web token ledger predates its inclusion in this repository.
-- Only replace those RPCs where the existing private ledger is installed.
do $cloud$
begin
    if to_regclass('nova_copilot_private.nova_copilot_token_ledger') is not null then
        if to_regclass('nova_copilot_private.nova_copilot_refill_balances') is null then
            raise exception 'Missing the cloud refill ledger';
        end if;
        execute $reserve$CREATE OR REPLACE FUNCTION public.nova_copilot_reserve_tokens(p_request_id uuid, p_reserved_tokens integer, p_mode text DEFAULT 'fast'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
    v_plan record;
    v_user_id uuid := auth.uid();
    v_email text := lower(btrim(coalesce(auth.jwt() ->> 'email', '')));
    v_now timestamptz := clock_timestamp();
    v_today date := (clock_timestamp() at time zone 'UTC')::date;
    v_is_owner boolean := false;
    v_minute_limit integer;
    v_usage nova_copilot_private.nova_copilot_usage%rowtype;
    v_retry_seconds integer;
    v_used_5h bigint := 0;
    v_used_7d bigint := 0;
    v_remaining_5h bigint := 0;
    v_remaining_7d bigint := 0;
    v_refill_balance bigint := 0;
    v_refill_reserved integer := 0;
    v_stale record;
    v_rows integer := 0;
begin
    if v_user_id is null then
        return jsonb_build_object('allowed', false, 'reason', 'unauthorized');
    end if;
    if p_request_id is null or p_reserved_tokens is null or p_reserved_tokens < 1 or p_reserved_tokens > 260000 then
        return jsonb_build_object('allowed', false, 'reason', 'invalid_reservation');
    end if;

    select exists (
        select 1
          from nova_copilot_private.nova_copilot_owner_profiles as profile
         where profile.user_id = v_user_id
    ) or (v_email <> '' and exists (
        select 1
          from nova_copilot_private.nova_copilot_owners as owner
         where owner.email = v_email
    )) into v_is_owner;
    select * into v_plan from nova_copilot_private.caelvyr_plan_limits(v_user_id, v_now, v_is_owner, 100000, 250000);
    v_minute_limit := case when v_is_owner then 30 else 10 end;

    insert into nova_copilot_private.nova_copilot_usage (
        user_id, usage_date, daily_count, minute_window_started_at, minute_count
    ) values (v_user_id, v_today, 0, v_now, 0)
    on conflict (user_id) do nothing;

    select usage.*
      into v_usage
      from nova_copilot_private.nova_copilot_usage as usage
     where usage.user_id = v_user_id
     for update;

    if v_usage.usage_date <> v_today then
        v_usage.usage_date := v_today;
        v_usage.daily_count := 0;
    end if;
    if v_now >= v_usage.minute_window_started_at + interval '1 minute' then
        v_usage.minute_window_started_at := v_now;
        v_usage.minute_count := 0;
    end if;
    if v_usage.token_window_started_at is null or v_now >= v_usage.token_window_started_at + interval '5 hours' then
        v_usage.token_window_started_at := v_now;
    end if;

    if v_usage.minute_count >= v_minute_limit then
        v_retry_seconds := greatest(1, ceil(extract(epoch from
            (v_usage.minute_window_started_at + interval '1 minute' - v_now)
        ))::integer);
        update nova_copilot_private.nova_copilot_usage as usage
           set usage_date = v_usage.usage_date,
               daily_count = v_usage.daily_count,
               minute_window_started_at = v_usage.minute_window_started_at,
               minute_count = v_usage.minute_count,
               token_window_started_at = v_usage.token_window_started_at,
               updated_at = v_now
         where usage.user_id = v_user_id;
        return jsonb_build_object('allowed', false, 'reason', 'rate_limit', 'retry_after_seconds', v_retry_seconds);
    end if;

    for v_stale in
        select ledger.request_id, ledger.refill_reserved_tokens
          from nova_copilot_private.nova_copilot_token_ledger as ledger
         where ledger.user_id = v_user_id
           and ledger.state = 'reserved'
           and ledger.created_at < v_now - interval '10 minutes'
         for update
    loop
        update nova_copilot_private.nova_copilot_token_ledger as ledger
           set state = 'cancelled'
         where ledger.request_id = v_stale.request_id
           and ledger.state = 'reserved';
        get diagnostics v_rows = row_count;
        if v_rows = 1 and v_stale.refill_reserved_tokens > 0 then
            insert into nova_copilot_private.nova_copilot_refill_balances as balance(user_id, available_tokens, updated_at)
            values (v_user_id, v_stale.refill_reserved_tokens, v_now)
            on conflict (user_id) do update
                set available_tokens = balance.available_tokens + excluded.available_tokens,
                    updated_at = excluded.updated_at;
        end if;
    end loop;

    select
        coalesce(sum(case when ledger.state = 'settled' then ledger.total_tokens else ledger.reserved_tokens end)
            filter (where ledger.created_at >= v_usage.token_window_started_at), 0),
        coalesce(sum(case when ledger.state = 'settled' then ledger.total_tokens else ledger.reserved_tokens end), 0)
      into v_used_5h, v_used_7d
      from nova_copilot_private.nova_copilot_token_ledger as ledger
     where ledger.user_id = v_user_id
       and ledger.created_at >= v_now - interval '7 days'
       and (ledger.state = 'settled' or (ledger.state = 'reserved' and ledger.created_at >= v_now - interval '10 minutes'));

    v_remaining_5h := case when v_plan.limit_5h is not null then greatest(0, v_plan.limit_5h - v_used_5h) end;
    v_remaining_7d := greatest(0, v_plan.limit_7d - v_used_7d);

    if not v_is_owner then
        v_refill_reserved := greatest(0, p_reserved_tokens - least(coalesce(v_remaining_5h, v_remaining_7d), v_remaining_7d));
        if v_refill_reserved > 0 then
            select balance.available_tokens
              into v_refill_balance
              from nova_copilot_private.nova_copilot_refill_balances as balance
             where balance.user_id = v_user_id
             for update;
            v_refill_balance := coalesce(v_refill_balance, 0);
            if v_refill_balance < v_refill_reserved then
                if v_remaining_5h is not null and v_remaining_5h <= v_remaining_7d then
                    return jsonb_build_object('allowed', false, 'reason', 'five_hour_limit',
                        'used_5h', v_used_5h, 'limit_5h', v_plan.limit_5h,
                        'remaining_5h', v_remaining_5h, 'refill_tokens', v_refill_balance,
                        'reset_5h_at', v_usage.token_window_started_at + interval '5 hours');
                end if;
                return jsonb_build_object('allowed', false, 'reason', 'weekly_limit',
                    'used_7d', v_used_7d, 'limit_7d', v_plan.limit_7d,
                    'remaining_7d', v_remaining_7d, 'refill_tokens', v_refill_balance);
            end if;

            update nova_copilot_private.nova_copilot_refill_balances as balance
               set available_tokens = balance.available_tokens - v_refill_reserved,
                   updated_at = v_now
             where balance.user_id = v_user_id
               and balance.available_tokens >= v_refill_reserved;
            get diagnostics v_rows = row_count;
            if v_rows <> 1 then
                return jsonb_build_object('allowed', false, 'reason', 'refill_balance_race');
            end if;
        end if;
    end if;

    update nova_copilot_private.nova_copilot_usage as usage
       set usage_date = v_usage.usage_date,
           daily_count = v_usage.daily_count + 1,
           minute_window_started_at = v_usage.minute_window_started_at,
           minute_count = v_usage.minute_count + 1,
           token_window_started_at = v_usage.token_window_started_at,
           updated_at = v_now
     where usage.user_id = v_user_id;

    insert into nova_copilot_private.nova_copilot_token_ledger (
        request_id, user_id, mode, reserved_tokens, refill_reserved_tokens
    ) values (
        p_request_id, v_user_id, left(coalesce(nullif(p_mode, ''), 'fast'), 32), p_reserved_tokens, v_refill_reserved
    );

    return jsonb_build_object('allowed', true, 'is_owner', v_is_owner, 'plan', v_plan.plan, 'plan_expires_at', v_plan.expires_at,
        'used_5h', v_used_5h + p_reserved_tokens, 'limit_5h', v_plan.limit_5h,
        'used_7d', v_used_7d + p_reserved_tokens, 'limit_7d', v_plan.limit_7d,
        'refill_reserved_tokens', v_refill_reserved);
end;
$function$;
$reserve$;
        execute $status$CREATE OR REPLACE FUNCTION public.nova_copilot_token_status()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
    v_plan record;
    v_user_id uuid := auth.uid();
    v_email text := lower(btrim(coalesce(auth.jwt() ->> 'email', '')));
    v_now timestamptz := statement_timestamp();
    v_is_owner boolean := false;
    v_window_started_at timestamptz;
    v_used_5h bigint := 0;
    v_used_7d bigint := 0;
    v_reset_5h timestamptz;
    v_reset_7d timestamptz;
    v_refill_tokens bigint := 0;
begin
    if v_user_id is null then
        return jsonb_build_object('authenticated', false, 'is_owner', false);
    end if;

    select exists (
        select 1
          from nova_copilot_private.nova_copilot_owner_profiles as profile
         where profile.user_id = v_user_id
    ) or (v_email <> '' and exists (
        select 1
          from nova_copilot_private.nova_copilot_owners as owner
         where owner.email = v_email
    )) into v_is_owner;
    select * into v_plan from nova_copilot_private.caelvyr_plan_limits(v_user_id, v_now, v_is_owner, 100000, 250000);

    select usage.token_window_started_at
      into v_window_started_at
      from nova_copilot_private.nova_copilot_usage as usage
     where usage.user_id = v_user_id;

    if v_plan.limit_5h is not null and v_window_started_at is not null and v_window_started_at > v_now - interval '5 hours' then
        select coalesce(sum(case when ledger.state = 'settled' then ledger.total_tokens else ledger.reserved_tokens end), 0)
          into v_used_5h
          from nova_copilot_private.nova_copilot_token_ledger as ledger
         where ledger.user_id = v_user_id
           and ledger.created_at >= v_window_started_at
           and (ledger.state = 'settled' or (ledger.state = 'reserved' and ledger.created_at >= v_now - interval '10 minutes'));
        v_reset_5h := v_window_started_at + interval '5 hours';
    end if;

    select
        coalesce(sum(case when ledger.state = 'settled' then ledger.total_tokens else ledger.reserved_tokens end), 0),
        min(ledger.created_at)
      into v_used_7d, v_reset_7d
      from nova_copilot_private.nova_copilot_token_ledger as ledger
     where ledger.user_id = v_user_id
       and ledger.created_at >= v_now - interval '7 days'
       and (ledger.state = 'settled' or (ledger.state = 'reserved' and ledger.created_at >= v_now - interval '10 minutes'));

    select coalesce(balance.available_tokens, 0)
      into v_refill_tokens
      from nova_copilot_private.nova_copilot_refill_balances as balance
     where balance.user_id = v_user_id;
    v_refill_tokens := coalesce(v_refill_tokens, 0);

    return jsonb_build_object(
        'authenticated', true,
        'is_owner', v_is_owner, 'plan', v_plan.plan, 'plan_expires_at', v_plan.expires_at,
        'used_5h', v_used_5h,
        'limit_5h', v_plan.limit_5h,
        'remaining_5h', case when v_plan.limit_5h is not null then greatest(0, v_plan.limit_5h - v_used_5h) end,
        'reset_5h_at', v_reset_5h,
        'used_7d', v_used_7d,
        'limit_7d', v_plan.limit_7d,
        'remaining_7d', case when v_plan.limit_7d is not null then greatest(0, v_plan.limit_7d - v_used_7d) end,
        'reset_7d_at', case when v_reset_7d is null then null else v_reset_7d + interval '7 days' end,
        'refill_tokens', v_refill_tokens
    );
end;
$function$;
$status$;
        revoke all on function public.nova_copilot_reserve_tokens(uuid,integer,text), public.nova_copilot_token_status() from public, anon;
        grant execute on function public.nova_copilot_reserve_tokens(uuid,integer,text), public.nova_copilot_token_status() to authenticated;
    end if;
end;
$cloud$;
