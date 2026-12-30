-- Use only in a disposable DB after applying both cloud plan migrations.
begin;
do $test$
declare
    u uuid := gen_random_uuid();
    guest uuid := gen_random_uuid();
    other_user uuid := gen_random_uuid();
    a jsonb;
    b jsonb;
    request jsonb := '{"tier":"plus","product":"example-plus","sku":"first","fen":100}';
    check_time timestamptz;
    fn text := 'public.caelvyr_jikeshou(uuid,text,jsonb)';
begin
    assert not has_function_privilege('authenticated',fn,'execute');
    assert not has_function_privilege('anon',fn,'execute');
    assert has_function_privilege('service_role',fn,'execute');
    assert not has_table_privilege('authenticated','nova_copilot_private.jikeshou_access','insert');
    insert into auth.users(id,email,email_confirmed_at,is_anonymous)
        values (u,u::text||'@example.test',now(),false),(other_user,other_user::text||'@example.test',now(),false),
               (guest,null,null,true);
    perform set_config('request.jwt.claim.sub',u::text,true);
    perform set_config('request.jwt.claims',jsonb_build_object('sub',u)::text,true);
    begin
        perform public.caelvyr_jikeshou(guest,'begin',request);
        assert false,'guest checkout';
    exception when raise_exception then assert sqlerrm='Permanent verified account required'; end;
    a := public.caelvyr_jikeshou(u,'begin',request);
    assert a->>'id' is not null and a=public.caelvyr_jikeshou(u,'begin',request);
    assert public.caelvyr_jikeshou(u,'begin',request||'{"tier":"pro"}'::jsonb)->>'conflict'='true';
    assert public.caelvyr_jikeshou(other_user,'history','{}')->'orders'='[]'::jsonb;
    assert public.nova_copilot_token_status()->>'plan'='free';
    perform public.caelvyr_jikeshou(u,'link',jsonb_build_object('id',a->>'id','until',now()+interval '30 min'));
    check_time := clock_timestamp();
    b := request || jsonb_build_object('decision','ALLOW','checked',check_time,'start',now()-interval '1 day','end',now()+interval '27 days');
    assert public.caelvyr_jikeshou(u,'sync',b)->>'plan'='plus';
    assert public.caelvyr_jikeshou(u,'sync',b)->>'plan'='plus';
    assert public.caelvyr_jikeshou(u,'history','{}')#>>'{orders,0,status}'='Access verified';
    assert public.caelvyr_jikeshou(u,'begin',request)->>'conflict'='true';
    assert public.nova_copilot_token_status()->>'limit_5h'='200000';
    assert public.nova_copilot_authorize_chat(gen_random_uuid(),'caelvyr/rapid',1200)->>'plan'='plus';
    assert (select plan from nova_copilot_private.caelvyr_plan_limits(u,now()+interval '27 days',false,1,1))='free';
    perform public.caelvyr_jikeshou(u,'sync',request || jsonb_build_object('decision','DENY','checked',clock_timestamp()));
    assert public.caelvyr_jikeshou(u,'sync',b)->>'plan'='free','stale ALLOW revived';
    perform public.caelvyr_jikeshou(u,'sync',b || jsonb_build_object('tier','pro','product','example-pro','checked',clock_timestamp()));
    assert public.nova_copilot_token_status()->>'plan'='pro';
    assert public.nova_copilot_token_status()->>'limit_5h' is null;
    assert public.nova_copilot_reserve_tokens(gen_random_uuid(),120000,'agent')->>'plan'='pro';
    for i in 1..20 loop
        assert public.caelvyr_jikeshou(u,'visit','{}')->>'plan'='pro';
    end loop;
    assert public.caelvyr_jikeshou(u,'visit','{}')->>'limited'='true';
    insert into nova_copilot_private.nova_copilot_owner_profiles(user_id) values(other_user);
    assert public.caelvyr_jikeshou(other_user,'begin',request)->>'conflict'='true';
end;
$test$;
rollback;
