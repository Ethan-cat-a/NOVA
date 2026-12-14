-- Read the current UTC-day chat credit balance without consuming a request.
-- Authorization and usage updates remain in nova_copilot_authorize_chat().
create or replace function public.nova_copilot_credit_status()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $function$
declare
    v_user_id uuid := auth.uid();
    v_email text := lower(btrim(coalesce(auth.jwt() ->> 'email', '')));
    v_today date := (now() at time zone 'UTC')::date;
    v_is_owner boolean;
    v_daily_limit integer;
    v_daily_count integer := 0;
    v_usage_date date;
begin
    if v_user_id is null then
        return jsonb_build_object('is_owner', false, 'remaining', 25, 'daily_limit', 25,
            'used', 0, 'resets_at', ((v_today + 1)::timestamp at time zone 'UTC'));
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

    v_daily_limit := case when v_is_owner then null else 25 end;

    select usage.daily_count, usage.usage_date
      into v_daily_count, v_usage_date
      from nova_copilot_private.nova_copilot_usage as usage
     where usage.user_id = v_user_id;

    if v_usage_date is distinct from v_today then
        v_daily_count := 0;
    end if;

    return jsonb_build_object(
        'is_owner', v_is_owner,
        'remaining', case when v_is_owner then null else greatest(0, v_daily_limit - coalesce(v_daily_count, 0)) end,
        'daily_limit', v_daily_limit,
        'used', coalesce(v_daily_count, 0),
        'resets_at', ((v_today + 1)::timestamp at time zone 'UTC')
    );
end;
$function$;

revoke all on function public.nova_copilot_credit_status() from public, anon;
grant execute on function public.nova_copilot_credit_status() to authenticated;
