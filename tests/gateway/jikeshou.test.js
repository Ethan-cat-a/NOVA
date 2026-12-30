const { test } = require("node:test");
const assert = require("node:assert/strict");
const { generateKeyPairSync, sign } = require("node:crypto");
const path = require("node:path");
const root = process.env.GATEWAY_DIR || path.resolve(__dirname, "../../nova-copilot-gateway");
const gatewayRequire = require("node:module").createRequire(path.resolve(root, "package.json"));
const { alipay, billing, verifiedDecision, offer, replyLimit } = gatewayRequire("./billing/jikeshou");
const endpoint = gatewayRequire("./api/billing");
const env = { ALIPAY_PLUS_PRODUCT_ID:"p1", ALIPAY_PRO_PRODUCT_ID:"p2", JIKESHOU_CHECKOUT_ENABLED:"true" };
const user = { id:"caelvyr-user", is_anonymous:false, email:"user@example.test", email_confirmed_at:"2026-01-01" };
const buy = { decision:"PURCHASE_REQUIRED", capability_status:"ENABLED" };
const valid = { decision:"ALLOW", valid_from:"2026-02-01 08:00:00", valid_until:"2026-03-01 08:00:00" };
const now = () => Date.parse("2026-02-01T00:00:00Z");
const sku = { price:"1.00", duration_period:"MONTH", sku_id:"monthly" };
const charge = { capability_status:"ENABLED", billing_mode:"ONE_TIME_DURATION", charging_options:[sku] };

test("SDK makes RSA2 requests, verifies signed responses, rejects invalid signatures and errors", async t => {
  const keys = generateKeyPairSync("rsa", {modulusLength:2048,publicKeyEncoding:{type:"spki",format:"pem"},
    privateKeyEncoding:{type:"pkcs8",format:"pem"}});
  const sdk = alipay({ ALIPAY_APP_ID:"test-app", ALIPAY_PRIVATE_KEY:keys.privateKey, ALIPAY_PUBLIC_KEY:keys.publicKey });
  const http = require("node:module").createRequire(gatewayRequire.resolve("alipay-sdk"))("urllib");
  let corrupt = false, code = "10000";
  t.mock.method(http.default,"request", async (url, opts) => {
    const query = new URL(url).searchParams;
    assert.equal(query.get("sign_type"), "RSA2");
    assert.equal(query.get("method"), "alipay.aipay.nowpaydirect.charge.query");
    assert.ok(query.get("sign"));
    assert.equal(JSON.parse(opts.data.biz_content).out_product_id, "p1");
    const data = { code, ...charge };
    const signature = sign("RSA-SHA256",Buffer.from(JSON.stringify(data)),keys.privateKey).toString("base64");
    if (corrupt) data.capability_status="DISABLED";
    return {status:200,headers:{},data:JSON.stringify({alipay_aipay_nowpaydirect_charge_query_response:data,sign:signature})};
  });
  const get = () => sdk("charge.query",{out_product_id:"p1"});
  assert.equal((await get()).billing_mode,"ONE_TIME_DURATION");
  corrupt=true;
  await assert.rejects(get());
  corrupt=false;code="40004";
  await assert.rejects(get(),/verification/);
  assert.throws(() => alipay({ALIPAY_APP_ID:"x",ALIPAY_PRIVATE_KEY:"x"}));
});

test("only the exact enabled monthly product is offered", () => {
  assert.equal(offer("plus",charge,buy).fen,100);
  assert.equal(offer("pro",charge,buy),null);
  assert.equal(offer("plus",charge,valid),null);
  assert.equal(offer("plus",charge,{ ...buy, decision:"DENY" }),null);
  for(const variation of [{billing_mode:"QUANTITY"},{capability_status:"PENDING"},{charging_options:[sku,sku]},
    {charging_options:[{...sku,duration_period:"WEEK"}]},{charging_options:[{...sku,price:"1.001"}]}])
    assert.equal(offer("plus",{...charge,...variation},buy),null);
});

test("calendar month uses Shanghai dates and exclusive end", () => {
  assert.equal(verifiedDecision(valid, now()).end,"2026-03-01T00:00:00.000Z");
  assert.throws(()=>verifiedDecision(valid,now()-1));
  assert.throws(()=>verifiedDecision(valid,Date.parse("2026-03-01T00:00:00Z")));
  assert.throws(()=>verifiedDecision({...valid,valid_until:"2026-02-30 08:00:00"},now()));
  assert.throws(()=>verifiedDecision({decision:"ALLOW"},now()));
  assert.throws(()=>verifiedDecision({decision:"UNKNOWN"},now()));
});

function fixture(config = env) {
  const state = {plan:"free",checked:new Date(now()).toISOString(),orders:[]};
  const calls = [];
  const decisions = {p1:buy,p2:buy};
  const api = async (method,data) => {
    calls.push({method,data});
    if (method==="charge.query") return {...charge,charging_options:[{...sku,price:data.out_product_id==="p1"?"1.00":"10.00"}]};
    assert.equal(data.external_buyer_id,user.id);
    if (method==="purchase.consult") return decisions[data.out_product_id];
    assert.equal(method,"purchase.create");
    assert.deepEqual(data,{out_request_no:"order",out_product_id:"p1",external_buyer_id:user.id,sku_id:"monthly"});
    return {purchase_qr_code:"https://mobilecodec.alipay.com/show.htm?code=TEST",expire_time:"2026-02-01 08:30:00"};
  };
  const rpc = async (action,data) => {
    if (action==="begin") return {id:"order",...data};
    if (action==="sync") {
      if(data.decision==="ALLOW") Object.assign(state,{plan:data.tier,product:data.product,expires:data.end});
      else if(state.plan===data.tier) Object.assign(state,{plan:"free",product:null});
    }
    return {...state};
  };
  return { ...billing(user,config,{api,rpc,now}),state,calls,decisions };
}

test("checkout never grants access, refresh restores ALLOW even off sale, chat rechecks revocation", async () => {
  const f = fixture();
  assert.deepEqual((await f.plans("catalog")).available,["plus","pro"]);
  assert.equal((await f.plans("checkout","plus")).checkout.id,"order");
  assert.equal((await f.plans("refresh")).plan,"free");
  f.decisions.p1={...valid,capability_status:"DISABLED"};
  assert.equal((await f.plans("refresh")).plan,"plus");
  assert.equal((await f.plans("checkout","plus")).checkout,undefined);
  assert.equal(await f.forChat(),"plus");
  f.decisions.p1={decision:"DENY"};
  assert.equal(await f.forChat(),"free");
  assert.equal(f.calls.filter(c=>c.method==="purchase.create").length,1);
});

test("no sale for owner, disabled checkout, guest, pending other tier, conflicting IDs or unknown tier", async () => {
  assert.throws(()=>billing({...user,is_anonymous:true},env));
  assert.throws(()=>billing(user,{...env,ALIPAY_PRO_PRODUCT_ID:"p1"}));
  const f=fixture();
  await assert.rejects(f.plans("checkout","owner"));
  f.state.pending="pro";
  await assert.rejects(f.plans("checkout","plus"));
  f.state.plan="owner";
  assert.equal((await f.plans("checkout","plus")).checkout,undefined);
  assert.equal(f.calls.filter(c=>c.method==="purchase.create").length,0);
  assert.deepEqual((await fixture({...env,JIKESHOU_CHECKOUT_ENABLED:"false"}).plans("catalog")).available,[]);
});

test("billing route rejects redirects, forged identity, price, success and missing authorization", async () => {
  for(const [method,authorization,body,status] of [["PUT",null,null,405],["POST",null,{},401],
    ...["user","amount","success","product","external_buyer_id"].map(k=>["POST","Bearer abc",{[k]:"fake"},400])]) {
    const res={setHeader(){},status(s){this.code=s;return this;},json(){}};
    await endpoint({method,headers:{authorization},body},res);
    assert.equal(res.code,status);
  }
});
test("long replies stay within the server tier and images keep the original cap", () => {
  assert.equal(replyLimit("free","fast"),4096);
  assert.equal(replyLimit("plus","fast"),8192);
  assert.equal(replyLimit("plus","thinker"),8192);
  assert.equal(replyLimit("plus","agent"),4096);
  assert.equal(replyLimit("pro","agent"),8192);
  assert.equal(replyLimit("owner","agent"),8192);
  assert.equal(replyLimit("pro","fast",["jpeg"]),4096);
});

test("pending purchase is restored on the next chat without a new checkout", async () => {
  const f=fixture();
  f.state.pending="plus";
  f.decisions.p1=valid;
  assert.equal(await f.forChat(),"plus");
  assert.deepEqual(f.calls.map(c=>c.method),["purchase.consult"]);
});

test("an unknown second product blocks checkout but cannot disable a verified active plan", async () => {
  const f=fixture();
  f.decisions.p2={decision:"UNKNOWN"};
  await assert.rejects(f.plans("checkout","plus"));
  f.decisions.p1=valid;
  assert.equal((await f.plans("refresh")).plan,"plus");
  f.decisions.p1={decision:"UNKNOWN"};
  await assert.rejects(f.forChat());
});

test("an incomplete merchant setup does not interrupt free chat or accept payments", async () => {
  const { merchantReady, chatBudget } = gatewayRequire("./billing/jikeshou");
  const partial = {...env, ALIPAY_APP_ID:"fixture", JIKESHOU_CHECKOUT_ENABLED:"false"};
  assert.equal(merchantReady(partial),false);
  assert.equal(await chatBudget(user,"fast",null,partial),4096);
  await assert.rejects(chatBudget(user,"fast",null,{...partial,JIKESHOU_CHECKOUT_ENABLED:"true"}));
  assert.equal(merchantReady({...partial,ALIPAY_PRIVATE_KEY:"a",ALIPAY_PUBLIC_KEY:"b",CAELVYR_BILLING_KEY:"c"}),true);
});

test("Pro checkout locks the monthly 1000 fen SKU and verified account", async () => {
  const api=async(method,data)=>{
    if(method==="purchase.consult") return buy;
    if(method==="charge.query") return {...charge,charging_options:[{...sku,price:data.out_product_id==="p2"?"10.00":"1.00"}]};
    assert.equal(method,"purchase.create");
    assert.equal(data.out_product_id,"p2");
    assert.equal(data.external_buyer_id,user.id);
    return {purchase_qr_code:"https://mobilecodec.alipay.com/show.htm?code=TEST",expire_time:"2026-02-01 08:30:00"};
  };
  const rpc=async(action,data)=>action==="begin"?{...data,id:"pro-order"}:{plan:"free"};
  const {checkout}=await billing(user,env,{api,rpc,now}).plans("checkout","pro");
  assert.deepEqual([checkout.tier,checkout.amountFen,checkout.currency,checkout.period],["pro",1000,"CNY","MONTH"]);
});

test("gateway uses a scoped key only for billing RPCs and leaves customer identity to Postgres", async t => {
  const {billingRPC, supabase} = gatewayRequire("./billing/jikeshou");
  const config={...env,CAELVYR_BILLING_KEY:"fixture",SUPABASE_URL:"https://account.invalid",SUPABASE_PUBLISHABLE_KEY:"public"};
  const requests=[];
  t.mock.method(global,"fetch",async(url,req)=>{
    requests.push({url,...req});
    return Response.json({ready:true,plan:"free",orders:[]});
  });
  await supabase(config,"/auth/v1/user","session");
  assert.equal(requests[0].headers["x-caelvyr-billing"],undefined);
  await billingRPC(config,null,"health");
  assert.equal(requests[1].headers.Authorization,undefined);
  await assert.rejects(billingRPC(config,null,"begin"));
  const view=await billing(user,config,{token:"session"}).plans("catalog");
  assert.deepEqual(view.available,[]);
  assert.equal(requests.length,4);
  for(const r of requests.slice(2)) {
    assert.equal(r.url,"https://account.invalid/rest/v1/rpc/caelvyr_billing");
    assert.equal(r.headers.Authorization,"Bearer session");
    assert.equal(r.headers["x-caelvyr-billing"],"fixture");
    assert.equal(r.redirect,"error");
    assert.deepEqual(Object.keys(JSON.parse(r.body)),["p_action","p_data"]);
  }
});
