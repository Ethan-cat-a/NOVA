# Alipay 即刻收 for Caelvyr Cloud

## List the products

1. Search **即刻收** in Alipay. If it does not appear, scan the Mini Program code in [Alipay’s direct integration guide](https://aipay.alipay.com/docs/vibe-pay/nowpay/direct/nowpay-direct.html). Complete the requested identity review and merchant agreement using the account that owns the Alipay developer app. Eligibility depends on Alipay’s review.
2. Create **two products**. Each needs its own product ID and one price option. Choose **时长包** and **一个月** for both. Describe the Mac app and cloud usage accurately, including the weekly allowance and no automatic renewal. Do not advertise 30 days.
3. Use the descriptions below, submit for review and wait until both are available. Open **商品详情**, copy each **商品 ID** and save it under its matching variable. Use the external product ID, separate from the App ID, SKU and payment number. The gateway looks up the SKU.
4. Manage listing changes, actual transactions and refunds in the Mini Program. Deactivating a product stops new sales. Existing buyers retain access while Alipay returns a current entitlement. Never reassign a product ID to a different plan.

| Product | Price | Suggested description | Variable |
|---|---:|---|---|
| Caelvyr Plus | ¥1 | 一个月使用权，不自动续费。云端五小时及每周用量均为免费版的两倍。Rapid 和 Precision 支持更长回复。 | ALIPAY_PLUS_PRODUCT_ID |
| Caelvyr Pro | ¥10 | 一个月使用权，不自动续费。云端无五小时用量上限，每周用量为免费版的十倍。Rapid、Precision 和 Agent 支持更长回复。 | ALIPAY_PRO_PRODUCT_ID |

Free keeps all current features. The larger reply budget raises the output ceiling from 4,096 to 8,192 tokens per model call in the listed text modes. The model may finish earlier. Vision limits stay unchanged. Owner receives all benefits. Short-term anti-spam limits apply on every plan.

## Before enabling sales

In Vercel, open **nova-v8 → Settings → Environment Variables** and select **Production**. Keep the two product IDs on the gateway. The Mac app sends the selected tier. It checks the returned tier, CNY amount, period and checkout expiry before showing an Alipay code.

| Variable | Where it comes from |
|---|---|
| ALIPAY_APP_ID | The merchant’s developer app with 即刻收 direct API access |
| ALIPAY_PRIVATE_KEY | The app’s RSA2 private key, saved as a server secret |
| ALIPAY_PUBLIC_KEY | The corresponding Alipay verification public key supplied by Alipay |
| CAELVYR_BILLING_KEY | A dedicated 32-byte random credential encoded as 64 lowercase hexadecimal characters, saved as a production secret |

The two product IDs alone cannot authorize a merchant request. During setup the billing endpoint returns CHECKOUT_UNAVAILABLE. The client still offers Free access. Keep the private keys out of chat, source files and client settings. Verify both listings with the read-only checker below before enabling sales. Use a dedicated test account without Owner access.

## Connect the gateway

- Obtain the direct API permissions, app ID and matching Alipay public key for the merchant's application. Configure RSA2 public-key mode. The app private key signs gateway requests and the Alipay public key verifies responses. Keep the private key and Caelvyr billing key in server secrets only. Never send them through chat, ship them to a client or add them to source control.
- Use [the environment template](../nova-copilot-gateway/.env.example) in the gateway project. Use PKCS#8 PEM for ALIPAY_PRIVATE_KEY and public-key PEM for ALIPAY_PUBLIC_KEY. Escaped newlines are accepted. Use the existing Supabase project URL, publishable key and server-only billing key. Keep JIKESHOU_CHECKOUT_ENABLED=false until ready. Set the Alipay configuration together, after migrating the database. Missing or invalid configuration can prevent account verification.
- Use a test database with the same two usage ledgers as the active gateway. Apply the [billing migration](../supabase/migrations/20261230131849_caelvyr_jikeshou.sql) after the [Cloud plans migration](../supabase/migrations/20261230110941_caelvyr_cloud_plans.sql). Next apply the [scoped billing migration](../supabase/migrations/20261230133033_caelvyr_billing_gateway.sql). Check all three SQL test files under tests/supabase in a disposable database only. These tests use fixtures and roll back.
- For a new project, generate a fresh CAELVYR_BILLING_KEY on a trusted machine. Store the SHA-256 digest of its 64-character UTF-8 representation in the single private nova_copilot_private.caelvyr_billing_config.verifier bytea column. Only the digest belongs in SQL. Keep the original credential in Vercel as a production secret. Never reuse production credentials in previews.
- Check GET /api/billing after deployment. The gateway asks Supabase to verify the server credential and returns database=connected on success. checkoutConfigured indicates whether the merchant variables and switch are set. Verify the actual products separately with the listing checker.
- For the repository gateway, install with `npm ci --prefix nova-copilot-gateway --ignore-scripts`. The separately deployed website uses a different chat ledger. To update that project, copy api/billing.js and billing/jikeshou.js preserving their relative paths, install `alipay-sdk@4.14.0` with `--save-exact`, and apply [the web gateway patch](../nova-copilot-gateway/billing/web-gateway.patch) at its root with `git apply`. Retain the existing web routes and reservation logic.
- In an environment with the merchant variables available, run `node scripts/check-jikeshou.cjs` from the repository root. It calls only charge.query. Expect both products to report ENABLED, ONE_TIME_DURATION and the exact prices above. This does not create a payment. Repeat after listing changes.
- Set JIKESHOU_CHECKOUT_ENABLED=true only in the intended environment and redeploy to offer new checkouts. Set it back to false and redeploy to pause new sales. Keep credentials in place to continue verification. Existing Alipay links may still be valid. The Mac client targets the same nova-v8.vercel.app gateway as chat, so use a test build pointing to the test gateway for isolated trials.

## How payment works

The Mac calls POST /api/billing with its bearer token and an action of catalog, checkout or refresh. Checkout also takes tier plus or pro. Supabase authenticates the user and the gateway uses their permanent account UUID as external_buyer_id. The billing RPC takes the account ID directly from the signed Supabase session and independently checks the server credential. Before merchant onboarding, signed-in users can still view plan and order history. No email, chat text or documents go to Alipay. Anonymous users cannot buy.

The gateway consults access for both products, checks the listing, and stores an account-bound checkout request with the exact product and SKU before purchase.create. A retry reuses that request. The Mac displays the returned Alipay QR image. There is no callback granting access. A repeated purchase.consult must confirm ALLOW and a valid Shanghai-time interval. A checkout reference identifies an attempt. Use the merchant’s Alipay records for payment receipts.

The same account cannot open a different checkout while the first link is pending or buy a second plan while one is active. The Mac checks for about a minute, then offers manual refresh. Pending purchases are also checked on the next signed-in chat. Verified time windows are mirrored in the private schema. A later DENY or PURCHASE_REQUIRED removes access. A verification outage blocks use of an existing paid entitlement until it can be checked again.

Both products are time passes. Alipay quota.verify and quota.refresh apply only to quantity packs. Caelvyr continues reserving and settling cloud tokens in its existing ledgers. A successful payment never clears previous usage.

## Test checklist

1. Run `node --test tests/gateway/*.test.js` and `bash tests/macos/run-reliability.sh` from the repository root. These tests use simulated payment responses. Run the SQL tests above.
2. Sign in with a verified test account that has no active plan and is not the owner. Check **Account → Plans**. Compare both prices. Guests and owners should see no buy buttons.
3. Open Plus, close the popover before paying, reopen it and resume. The same pending checkout should appear. No access should be granted. Confirm a disabled listing disappears for new buyers.
4. Only if prepared to pay, check the merchant, product and ¥1 amount on the Alipay screen before confirming. A live scan and confirmation spends real money. Use **Check payment** or reopen **Plans → Refresh**. Verify Plus, expiry, both doubled allowances and history. Refresh twice and sign in on another device. The expiry must stay unchanged.
5. Test Pro with a separate verified account or after expiry. Confirm the ¥10 amount before choosing to pay. Check the weekly-only meter, longer Agent output budget and preservation of prior usage. Check real order status in 即刻收. If payment is pending, avoid a second payment and refresh later.
6. Confirm that an expired or revoked entitlement falls back to Free. Test signature failures, conflicting attempts and expiry boundaries with fixtures. Avoid changing the production clock or editing paid records.
