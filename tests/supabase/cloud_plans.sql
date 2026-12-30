-- Disposable database only. The fixture is rolled back even on success.
begin;
do $tests$
declare
  uid uuid := gen_random_uuid();
  other_uid uuid := gen_random_uuid();
  guest uuid := gen_random_uuid();
  a jsonb;
  b jsonb;
  order_fn text := 'public.caelvyr_apply_paid_order(uuid,text,text,text,integer,text)';
begin
  assert not has_function_privilege('authenticated',order_fn,'execute');
  assert not has_function_privilege('anon',order_fn,'execute');
  assert has_function_privilege('service_role',order_fn,'execute');
  assert not has_table_privilege('authenticated','nova_copilot_private.caelvyr_plan_purchases','insert');
  insert into auth.users(id,is_anonymous) values (uid,false),(other_uid,false),(guest,true);
  perform set_config('request.jwt.claim.sub',uid::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',uid,'user_metadata',jsonb_build_object('plan','pro'))::text,true);
  a := public.nova_copilot_token_status();
  assert a->>'plan'='free' and a->>'limit_5h'='100000' and a->>'limit_7d'='250000';
  assert public.nova_copilot_reserve_tokens(gen_random_uuid(),100001,'fast')->>'reason'='five_hour_limit';
  begin
    perform public.caelvyr_apply_paid_order(uid,'fixture','wrong','pro',100,'CNY');
    assert false,'Pro accepted Plus price';
  exception when raise_exception then assert sqlerrm='Invalid paid order'; end;
  begin
    perform public.caelvyr_apply_paid_order(uid,'fixture','currency','plus',100,'USD');
    assert false,'Wrong currency accepted';
  exception when raise_exception then assert sqlerrm='Invalid paid order'; end;
  begin
    perform public.caelvyr_apply_paid_order(guest,'fixture','guest','plus',100,'CNY');
    assert false,'Guest accepted';
  exception when raise_exception then assert sqlerrm='A permanent account is required'; end;
  a := public.caelvyr_apply_paid_order(uid,'fixture','payment1','plus',100,'CNY');
  assert a->>'applied'='true';
  b := public.caelvyr_apply_paid_order(uid,'fixture','payment1','plus',100,'CNY');
  assert b->>'applied'='false' and a->>'expires_at'=b->>'expires_at';
  begin
    perform public.caelvyr_apply_paid_order(other_uid,'fixture','payment1','plus',100,'CNY');
    assert false,'Receipt transferred';
  exception when raise_exception then assert sqlerrm='Payment already bound to another order'; end;
  b := public.caelvyr_apply_paid_order(uid,'fixture','payment2','plus',100,'CNY');
  assert (b->>'expires_at')::timestamptz - (a->>'expires_at')::timestamptz = interval '720 hours';
  -- The status RPC reads statement_timestamp(). This whole DO block is
  -- one statement, so simulate the previous day's completed purchase.
  update nova_copilot_private.caelvyr_plan_purchases set starts_at=starts_at-interval '24 hours',expires_at=expires_at-interval '24 hours' where user_id=uid;
  a := public.nova_copilot_token_status();
  assert a->>'plan'='plus' and (a->>'plan_expires_at')::timestamptz=(b->>'expires_at')::timestamptz-interval '24 hours';
  assert a->>'limit_5h'='200000' and a->>'limit_7d'='500000';
  assert public.nova_copilot_reserve_tokens(gen_random_uuid(),200000,'fast')->>'allowed'='true';
  assert public.nova_copilot_reserve_tokens(gen_random_uuid(),1,'fast')->>'reason'='five_hour_limit';
  assert public.nova_copilot_authorize_chat(gen_random_uuid(),'caelvyr/rapid',240000)->>'allowed'='true';
  assert public.nova_copilot_credit_status()->>'five_hour_percent'='100';
  update nova_copilot_private.caelvyr_plan_purchases set starts_at=starts_at-interval '61 days',expires_at=expires_at-interval '61 days' where user_id=uid;
  assert public.nova_copilot_token_status()->>'plan'='free';
  perform public.caelvyr_apply_paid_order(uid,'fixture','payment3','pro',1000,'CNY');
  update nova_copilot_private.caelvyr_plan_purchases set starts_at=starts_at-interval '24 hours',expires_at=expires_at-interval '24 hours' where user_id=uid and plan='pro';
  a := public.nova_copilot_token_status();
  assert a->>'plan'='pro' and a->>'limit_5h' is null and a->>'reset_5h_at' is null and a->>'limit_7d'='2500000';
  assert public.nova_copilot_reserve_tokens(gen_random_uuid(),260000,'agent')->>'refill_reserved_tokens'='0';
  assert public.nova_copilot_authorize_chat(gen_random_uuid(),'caelvyr/agent',250000)->>'allowed'='true';
  assert public.nova_copilot_credit_status()->>'five_hour_percent'='0';
  insert into nova_copilot_private.nova_copilot_token_ledger(request_id,user_id,reserved_tokens,total_tokens,state)
    select gen_random_uuid(),uid,204000,204000,'settled' from generate_series(1,10);
  assert public.nova_copilot_reserve_tokens(gen_random_uuid(),1,'fast')->>'reason'='weekly_limit';
  insert into nova_copilot_private.nova_copilot_refill_balances(user_id,available_tokens) values (uid,30);
  assert public.nova_copilot_reserve_tokens(gen_random_uuid(),20,'fast')->>'refill_reserved_tokens'='20';
  update nova_copilot_private.nova_copilot_usage set minute_count=10, minute_window_started_at=clock_timestamp() where user_id=uid;
  assert public.nova_copilot_reserve_tokens(gen_random_uuid(),1,'fast')->>'reason'='rate_limit';
  insert into nova_copilot_private.nova_copilot_owner_profiles(user_id) values (uid);
  assert public.nova_copilot_token_status()->>'plan'='owner';
  assert public.nova_copilot_reserve_tokens(gen_random_uuid(),260000,'agent')->>'allowed'='true';
end;
$tests$;
rollback;
