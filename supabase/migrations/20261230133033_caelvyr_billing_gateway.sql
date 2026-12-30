-- The Mac never receives the billing gateway credential. The API authenticates
-- the account with its own JWT, and checks a second, server-only credential.
set local lock_timeout = '3s';
create table nova_copilot_private.caelvyr_billing_config (
    singleton boolean primary key default true check (singleton),
    verifier bytea not null check (octet_length(verifier) = 32)
);
alter table nova_copilot_private.caelvyr_billing_config enable row level security;
revoke all on nova_copilot_private.caelvyr_billing_config from public, anon, authenticated, service_role;

create function nova_copilot_private.billing_gateway(p_action text,p_data jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
    credential text := nullif(current_setting('request.headers',true),'')::jsonb->>'x-caelvyr-billing';
    buyer uuid := auth.uid();
begin
    if credential is null or length(credential) <> 64 or not exists (
        select 1 from nova_copilot_private.caelvyr_billing_config
         where verifier=pg_catalog.sha256(pg_catalog.convert_to(credential,'UTF8'))
    ) then
        raise insufficient_privilege using message='Gateway verification required';
    end if;
    -- The health check validates the server configuration without creating a user.
    if p_action='health' then return jsonb_build_object('ready',true); end if;
    if buyer is null or p_action is null or p_action not in ('visit','history','state','sync','begin','link')
       or p_data is null or jsonb_typeof(p_data) <> 'object' or p_data ?| array['user_id','p_user','external_buyer_id']
    then raise insufficient_privilege using message='Invalid billing context'; end if;
    return nova_copilot_private.jikeshou(buyer,p_action,p_data);
end;
$$;
revoke all on function nova_copilot_private.billing_gateway(text,jsonb) from public, anon, authenticated, service_role;
grant execute on function nova_copilot_private.billing_gateway(text,jsonb) to authenticated, anon;

create function public.caelvyr_billing(p_action text,p_data jsonb)
returns jsonb language sql security invoker set search_path = ''
begin atomic
    select nova_copilot_private.billing_gateway(p_action,p_data);
end;
revoke all on function public.caelvyr_billing(text,jsonb) from public, anon, authenticated, service_role;
grant execute on function public.caelvyr_billing(text,jsonb) to authenticated, anon;
