"use strict";
const { billingRPC, merchantReady, billing, BillingError, supabase } = require("../billing/jikeshou");

module.exports = async function handler(req, res) {
  res.setHeader("Cache-Control", "private, no-store");
  const reply = (status, data) => res.status(status).json(data);
  if (req.method === "GET") {
    res.setHeader("Cache-Control", "public, s-maxage=60");
    try {
      const status = await billingRPC(process.env, null, "health");
      if (status.ready === true) return reply(200, {
        database: "connected",
        checkoutConfigured: merchantReady(process.env) && process.env.JIKESHOU_CHECKOUT_ENABLED === "true"
      });
    } catch { /* Do not return database or key details. */ }
    return reply(503, { error: "Billing database unavailable." });
  }
  if (req.method !== "POST") return reply(405, { error: "POST required." });
  const token = /^Bearer ([A-Za-z0-9._~-]+)$/i.exec(req.headers.authorization || "")?.[1];
  if (!token) return reply(401, { error: "Sign in to view plans." });
  const body = req.body;
  if (!body || typeof body !== "object" || Object.keys(body).some(k => !["action","tier"].includes(k)))
    return reply(400, { error: "Invalid billing request." });
  if (body.action === "checkout" && !merchantReady(process.env))
    return reply(503, { code: "CHECKOUT_UNAVAILABLE", error: "Alipay checkout is not available yet." });
  try {
    const user = await supabase(process.env, "/auth/v1/user", token);
    const result = await billing(user, process.env, { token }).plans(body.action, body.tier);
    return reply(200, result);
  } catch (error) {
    // SDK exceptions can include the signed payload, QR links and identity data.
    if (error instanceof BillingError) return reply(error.status, { error: error.message });
    return reply(503, { error: "Couldn’t confirm Alipay status. Refresh before paying again." });
  }
};
