-- Disposable database only.
begin;
insert into nova_copilot_private.caelvyr_billing_config(verifier)
values (sha256(convert_to(repeat('x',64),'UTF8')));
insert into auth.users(id,email,email_confirmed_at,is_anonymous) values
 ('10000000-0000-4000-8000-000000000001','fixture@example.test',now(),false),
 ('10000000-0000-4000-8000-000000000002','other@example.test',now(),false),
 ('10000000-0000-4000-8000-000000000003',null,null,true);
set local role anon;
do $$
begin
    assert not has_schema_privilege(current_user,'nova_copilot_private','usage');
    begin
        perform public.caelvyr_billing('health','{}');
        assert false,'missing credential';
    exception when insufficient_privilege then null; end;
    perform set_config('request.headers',json_build_object('x-caelvyr-billing',repeat('x',64))::text,true);
    assert public.caelvyr_billing('health','{}')->>'ready'='true';
    begin
        perform public.caelvyr_billing('state','{}');
        assert false,'no buyer';
    exception when insufficient_privilege then null; end;
end;
$$;
set local role authenticated;
do $$
declare
    data jsonb := '{"tier":"plus","product":"fixture","sku":"monthly","fen":100}';
begin
    perform set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
    perform set_config('request.headers',json_build_object('x-caelvyr-billing',repeat('w',64))::text,true);
    begin
        perform public.caelvyr_billing('sync',data);
        assert false,'wrong key';
    exception when insufficient_privilege then null; end;
    perform set_config('request.headers',json_build_object('x-caelvyr-billing',repeat('x',64))::text,true);
    begin
        perform public.caelvyr_billing('begin',data || '{"p_user":"another buyer"}'::jsonb);
        assert false,'client-chosen account';
    exception when insufficient_privilege then null; end;
    assert public.caelvyr_billing('begin',data)->>'id' is not null;
    assert public.caelvyr_billing('history','{}')->>'pending'='plus';
    perform set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000002',true);
    assert public.caelvyr_billing('history','{}')->'orders'='[]'::jsonb;
    perform set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000003',true);
    begin
        perform public.caelvyr_billing('begin',data);
        assert false,'anonymous user';
    exception when raise_exception then assert sqlerrm='Permanent verified account required'; end;
end;
$$;
rollback;
