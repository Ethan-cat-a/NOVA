"use strict";

const tiers = ["plus", "pro"];
const price = { plus: 100, pro: 1000 };
const methodPrefix = "alipay.aipay.nowpaydirect.";

class BillingError extends Error {
  constructor(status, message) { super(message); this.status = status; }
}
function unavailable() {
  throw new BillingError(503, "Alipay verification is unavailable. Refresh later before paying again.");
}

function shanghai(value) {
  if (!/^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d$/.test(value)) unavailable();
  const local = value.replace(" ", "T");
  const date = Date.parse(local + "+08:00");
  if (!Number.isFinite(date) || new Date(date + 28800000).toISOString().slice(0,19) !== local) unavailable();
  return new Date(date).toISOString();
}

function verifiedDecision(result, now) {
  const { decision } = result;
  if (decision === "DENY" || decision === "PURCHASE_REQUIRED") return { decision };
  if (decision !== "ALLOW") unavailable();
  const start = shanghai(result.valid_from);
  const end = shanghai(result.valid_until);
  if (Date.parse(start) > now || now >= Date.parse(end)) unavailable();
  return { decision, start, end };
}

function offer(tier, charge, consult) {
  if (charge.capability_status !== "ENABLED" || charge.billing_mode !== "ONE_TIME_DURATION" ||
      consult.capability_status !== "ENABLED" || consult.decision !== "PURCHASE_REQUIRED" ||
      !Array.isArray(charge.charging_options) || charge.charging_options.length !== 1) return null;
  const option = charge.charging_options[0];
  if (option?.duration_period !== "MONTH" || typeof option.price !== "string" ||
      !/^\d{1,6}(?:\.\d{1,2})?$/.test(option.price) || Math.round(Number(option.price)*100) !== price[tier] ||
      typeof option.sku_id !== "string" || !option.sku_id.trim() || option.sku_id.length > 64) return null;
  return { tier, sku: option.sku_id, fen: price[tier] };
}

function alipay(env) {
  const { AlipaySdk } = require("alipay-sdk");
  const key = name => env[name]?.replace(/\\n/g, "\n").trim();
  const privateKey = key("ALIPAY_PRIVATE_KEY");
  const alipayPublicKey = key("ALIPAY_PUBLIC_KEY");
  if (!env.ALIPAY_APP_ID?.trim() || !privateKey || !alipayPublicKey) unavailable();
  const sdk = new AlipaySdk({
    appId: env.ALIPAY_APP_ID.trim(), privateKey, alipayPublicKey,
    keyType: privateKey.includes("BEGIN RSA PRIVATE KEY") ? "PKCS1" : "PKCS8",
    signType: "RSA2", charset: "utf-8", version: "1.0", camelcase: false,
    gateway: "https://openapi.alipay.com/gateway.do", timeout: 6000
  });
  return async (method, bizContent) => {
    const data = await sdk.exec(methodPrefix + method, { bizContent }, { validateSign: true });
    if (data?.code !== "10000") unavailable();
    return data;
  };
}

async function supabase(env, path, token, body) {
  const key = env.SUPABASE_PUBLISHABLE_KEY;
  const rpc = path === "/rest/v1/rpc/caelvyr_billing";
  if (!key || !env.SUPABASE_URL || (!token && (!rpc || body?.p_action !== "health"))) unavailable();
  const headers = { apikey: key, "Content-Type": "application/json" };
  if (token) headers.Authorization = "Bearer " + token;
  if (rpc) {
    if (!env.CAELVYR_BILLING_KEY) unavailable();
    headers["x-caelvyr-billing"] = env.CAELVYR_BILLING_KEY;
  }
  const response = await fetch(env.SUPABASE_URL + path, {
    method: body ? "POST" : "GET", redirect: "error", signal: AbortSignal.timeout(6000),
    headers, body: body && JSON.stringify(body)
  });
  if (!rpc && [400,401,403].includes(response.status)) throw new BillingError(401, "Sign in again.");
  if (!response.ok) unavailable();
  return response.json();
}

function billingRPC(env, token, action, data = {}) {
  return supabase(env, "/rest/v1/rpc/caelvyr_billing", token, { p_action: action, p_data: data });
}

function billing(user, env = process.env, deps = {}) {
  if (!user?.id || user.is_anonymous !== false || !user.email_confirmed_at || !user.email)
    throw new BillingError(403, "Sign in with a verified Caelvyr account first.");
  const ids = { plus: env.ALIPAY_PLUS_PRODUCT_ID?.trim(), pro: env.ALIPAY_PRO_PRODUCT_ID?.trim() };
  if (!ids.plus || !ids.pro || ids.plus === ids.pro || tiers.some(t => ids[t].length > 128)) unavailable();
  let client = deps.api;
  const api = (method, body) => (client ||= alipay(env))(method, body);
  const rpc = deps.rpc || ((action, data) => billingRPC(env, deps.token, action, data));
  const now = deps.now || Date.now;

  async function consult(tier, checked) {
    const product = ids[tier];
    const result = await api("purchase.consult", { out_product_id: product, external_buyer_id: user.id });
    const access = verifiedDecision(result, now());
    const state = await rpc("sync", { tier, product, checked, ...access });
    return { state, result };
  }

  async function forChat() {
    const state = await rpc("state");
    // The Mac may have closed immediately after the QR scan. Recover the
    // pending purchase on the next chat, without submitting another order.
    if (!state.product && state.plan === "free" && tiers.includes(state.pending)) {
      try {
        const fresh = await consult(state.pending, state.checked);
        return fresh.state.plan;
      } catch {
        return "free";
      }
    }
    if (!state.product) return state.plan;
    if (ids[state.plan] !== state.product) unavailable();
    const fresh = await consult(state.plan, state.checked);
    if (fresh.state.product && (fresh.state.product !== state.product || fresh.result.decision !== "ALLOW")) unavailable();
    return fresh.state.plan;
  }

  async function plans(action, tier) {
    if (!["catalog", "refresh", "checkout"].includes(action) || (action === "checkout" && !tiers.includes(tier)))
      throw new BillingError(400, "Choose Plus or Pro.");
    const initial = await rpc("visit");
    if (initial.limited) throw new BillingError(429, "Wait a minute before checking payment again.");
    const summary = state => ({ plan: state.plan, expires: state.expires, pending: state.pending,
      orders: state.orders || [], available: [] });
    if (initial.plan === "owner") return summary(initial);
    // Account and history stay available before merchant onboarding finishes.
    if (!deps.api && !merchantReady(env)) {
      if (action === "checkout") throw new BillingError(503, "Alipay checkout is not available yet.");
      return summary(await rpc("history"));
    }
    // A second product being unavailable must not block verification of an
    // existing plan. Never open a new checkout if either decision is unknown.
    const results = await Promise.allSettled(tiers.map(t => consult(t, initial.checked)));
    const state = await rpc("history");
    const view = summary(state);
    if (results.some(r => r.status === "rejected")) {
      const active = results[tiers.indexOf(state.plan)];
      if (state.product && active?.status === "fulfilled" && active.value.result.decision === "ALLOW") return view;
      unavailable();
    }
    if (state.plan !== "free" || action === "refresh" || env.JIKESHOU_CHECKOUT_ENABLED !== "true") return view;
    const offers = await Promise.all(tiers.map(async (t, index) => {
      if (state.pending && state.pending !== t) return null;
      const result = results[index].value.result;
      if (result.decision !== "PURCHASE_REQUIRED") return null;
      const charge = await api("charge.query", { out_product_id: ids[t] });
      return offer(t, charge, result);
    }));
    view.available = offers.filter(Boolean).map(item => item.tier);
    if (action === "catalog") return view;
    const item = offers.find(option => option?.tier === tier);
    if (!item) throw new BillingError(409, "This plan is unavailable. Refresh Plans.");
    const order = await rpc("begin", { ...item, product: ids[tier] });
    if (!order.id || order.sku !== item.sku || order.product !== ids[tier])
      throw new BillingError(409, "Another checkout or plan is active. Refresh Plans.");
    // The same account and request always use the same parameters, even after a timeout.
    const result = await api("purchase.create", {
      out_request_no: order.id, out_product_id: order.product,
      external_buyer_id: user.id, sku_id: order.sku
    });
    const until = shanghai(result.expire_time);
    const qr = result.purchase_qr_code;
    if (typeof qr !== "string" || qr.length > 512 || !qr.length) unavailable();
    const url = new URL(qr);
    if (url.protocol !== "https:" || !url.hostname.endsWith(".alipay.com") || url.username || url.password || url.port) unavailable();
    await rpc("link", { id: order.id, until });
    if (now() >= Date.parse(until)) throw new BillingError(409, "Checkout expired. Refresh Plans.");
    return { ...view, available: [], pending: tier, checkout: {
      id: order.id, qr, until, tier, amountFen: item.fen, currency: "CNY", period: "MONTH"
    } };
  }
  return { plans, forChat };
}

function merchantReady(env) {
  return ["ALIPAY_APP_ID", "ALIPAY_PRIVATE_KEY", "ALIPAY_PUBLIC_KEY",
    "ALIPAY_PLUS_PRODUCT_ID", "ALIPAY_PRO_PRODUCT_ID", "CAELVYR_BILLING_KEY"]
    .every(name => !!env[name]?.trim()) &&
    env.ALIPAY_PLUS_PRODUCT_ID.trim() !== env.ALIPAY_PRO_PRODUCT_ID.trim();
}

async function chatBudget(user, mode, images, env = process.env, token) {
  if (user.is_anonymous) return 4096;
  if (!merchantReady(env)) {
    if (env.JIKESHOU_CHECKOUT_ENABLED === "true") unavailable();
    return 4096;
  }
  const plan = await billing(user, env, { token }).forChat();
  return replyLimit(plan, mode, images);
}

function replyLimit(plan, mode, images) {
  if (images) return 4096;
  if (["fast","thinker"].includes(mode) && ["plus","pro","owner"].includes(plan)) return 8192;
  if (mode === "agent" && ["pro","owner"].includes(plan)) return 8192;
  return 4096;
}

module.exports = { billingRPC, merchantReady, alipay, billing, BillingError, chatBudget, replyLimit, supabase, verifiedDecision, offer };
