// Read-only merchant readiness check. No user or order data is requested.
const { alipay, offer } = require("../nova-copilot-gateway/billing/jikeshou");

async function check() {
  const products = [process.env.ALIPAY_PLUS_PRODUCT_ID?.trim(), process.env.ALIPAY_PRO_PRODUCT_ID?.trim()];
  if (!products.every(Boolean) || products[0] === products[1]) {
    console.error("Set two distinct Plus and Pro product IDs.");
    process.exitCode = 1;
    return;
  }
  const api = alipay(process.env);
  for (const [i, tier] of ["plus","pro"].entries()) {
    const charge = await api("charge.query", { out_product_id: products[i] });
    // Check the listing independently of any individual buyer decision.
    const item = offer(tier, charge, { capability_status:"ENABLED", decision:"PURCHASE_REQUIRED" });
    if (!item) process.exitCode = 1;
    console.log(tier, charge.capability_status, charge.billing_mode,
      item ? "CNY " + item.fen / 100 + " per calendar month" : "Check listing, period, price and SKU");
  }
}
check().catch(() => {
  console.error("Cannot verify merchant response. Check keys, permissions, product ownership and network.");
  process.exitCode = 1;
});
