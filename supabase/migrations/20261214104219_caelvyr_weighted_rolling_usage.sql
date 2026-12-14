-- Caelvyr meters NOVA V8 estimates and gateway-reported tokens with model weights.
-- No prompts, completions, or document content are stored in usage events.

create table nova_copilot_private.caelvyr_usage_events (
    request_id uuid primary key,
    user_id uuid not null references auth.users(id) on delete cascade,
    model_id text not null,
    model_multiplier numeric(4,2) not null check (model_multiplier >= 1),
    reserved_tokens integer not null default 0 check (reserved_tokens >= 0),
    input_tokens integer,
    output_tokens integer,
    usage_is_estimated boolean not null default true,
    weighted_tokens integer not null default 0 check (weighted_tokens >= 0),
    status text not null check (status in ('reserved', 'completed', 'refunded')),
    owner_at_request boolean not null default false,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    check (input_tokens is null or input_tokens >= 0),
    check (output_tokens is null or output_tokens >= 0)
);

create index caelvyr_usage_events_user_created_idx
    on nova_copilot_private.caelvyr_usage_events (user_id, created_at desc)
    where status in ('reserved', 'completed') and owner_at_request = false;

alter table nova_copilot_private.caelvyr_usage_events enable row level security;
revoke all on table nova_copilot_private.caelvyr_usage_events from public, anon, authenticated;

-- Read-only usage summary. Percentages are exposed to the app; exact balances are not.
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

    if v_is_owner then
        return jsonb_build_object(
            'is_owner', true,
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
        'is_owner', false,
        'five_hour_percent', least(100, ceil(v_five_hour_used * 100.0 / 120000)::integer),
        'weekly_percent', least(100, ceil(v_week_used * 100.0 / 600000)::integer),
        'five_hour_resets_at', v_five_hour_resets_at,
        'weekly_resets_at', v_week_resets_at
    );
end;
$function$;

revoke all on function public.nova_copilot_credit_status() from public, anon;
grant execute on function public.nova_copilot_credit_status() to authenticated;

-- Reserve a weighted input-plus-output token allowance before contacting the model.
-- Actual token usage replaces the reservation when the gateway settles the request.
create or replace function public.nova_copilot_authorize_chat(
    p_request_id uuid,
    p_model_id text,
    p_estimated_tokens integer
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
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
                return jsonb_build_object('allowed', true, 'is_owner', v_is_owner, 'request_id', p_request_id);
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
            'is_owner', v_is_owner,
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

    if not v_is_owner and v_five_hour_used + v_reserved_tokens > 120000 then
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

    if not v_is_owner and v_week_used + v_reserved_tokens > 600000 then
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
        'is_owner', v_is_owner,
        'request_id', p_request_id,
        'retry_after_seconds', 0
    );
end;
$function$;

revoke all on function public.nova_copilot_authorize_chat(uuid, text, integer) from public, anon;
grant execute on function public.nova_copilot_authorize_chat(uuid, text, integer) to authenticated;

-- Replace the reservation on success or release it on any upstream failure/cancellation.
create or replace function public.nova_copilot_settle_chat(
    p_request_id uuid,
    p_succeeded boolean,
    p_input_tokens integer,
    p_output_tokens integer,
    p_usage_is_estimated boolean default true
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
    v_user_id uuid := auth.uid();
    v_event nova_copilot_private.caelvyr_usage_events%rowtype;
    v_input_tokens integer := least(1000000, greatest(0, coalesce(p_input_tokens, 0)));
    v_output_tokens integer := least(1000000, greatest(0, coalesce(p_output_tokens, 0)));
    v_is_estimated boolean := coalesce(p_usage_is_estimated, true);
begin
    if v_user_id is null or p_request_id is null then
        return jsonb_build_object('settled', false, 'reason', 'unauthorized');
    end if;

    update nova_copilot_private.caelvyr_usage_events as event
       set status = case when p_succeeded then 'completed' else 'refunded' end,
           reserved_tokens = 0,
           input_tokens = case when p_succeeded then v_input_tokens else null end,
           output_tokens = case when p_succeeded then v_output_tokens else null end,
           usage_is_estimated = case when p_succeeded then v_is_estimated else true end,
           weighted_tokens = case
               when p_succeeded then greatest(1, ceil((v_input_tokens + v_output_tokens) * event.model_multiplier)::integer)
               else 0
           end,
           updated_at = clock_timestamp()
     where event.request_id = p_request_id
       and event.user_id = v_user_id
       and event.status = 'reserved'
    returning event.* into v_event;

    if found then
        return jsonb_build_object('settled', true, 'status', v_event.status);
    end if;

    select event.* into v_event
      from nova_copilot_private.caelvyr_usage_events as event
     where event.request_id = p_request_id
       and event.user_id = v_user_id;
    if found and ((p_succeeded and v_event.status = 'completed') or (not p_succeeded and v_event.status = 'refunded')) then
        return jsonb_build_object('settled', true, 'status', v_event.status);
    end if;
    return jsonb_build_object('settled', false, 'reason', 'reservation_not_found');
end;
$function$;

revoke all on function public.nova_copilot_settle_chat(uuid, boolean, integer, integer, boolean) from public, anon;
grant execute on function public.nova_copilot_settle_chat(uuid, boolean, integer, integer, boolean) to authenticated;
