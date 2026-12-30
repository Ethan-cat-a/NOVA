# Caelvyr account limits and owner access

The migrations create private owner and usage tables, guest authorization, and one-time owner-code redemption. The owner-code table stores only a SHA-256 hash; the plaintext code is provisioned privately and must never be committed to the public repository.

For guest profiles, enable **Allow anonymous sign-ins** in the Supabase dashboard under **Authentication → Sign In / Providers**. The Mac and Windows apps create an anonymous profile on the first chat request, without asking the user to register. Supabase guest users receive the `authenticated` role and an `is_anonymous` claim. A guest profile is not recoverable after its local session data is cleared, so its usage history is per profile. See [Supabase Anonymous Sign-Ins](https://supabase.com/docs/guides/auth/auth-anonymous).

The deployed Mac token budget uses 100,000 weighted tokens per five-hour window and 250,000 across seven days, with a 10-per-minute request limit. Model weights are Rapid 1×, Precision 1.5×, and Agent 2×. Owner profiles bypass the usage limits and retain a 30-per-minute anti-spam limit. Caelvyr estimates NOVA V8 token counts from text length and reserves them through `nova_copilot_reserve_tokens`, then settles or cancels each request. Direct callers of NOVA V8 that bypass those RPCs are outside this ledger.

The current Mac app reads `nova_copilot_token_status()` and presents usage as percentages. It reserves through `nova_copilot_reserve_tokens()`, then calls `nova_copilot_settle_tokens()` or `nova_copilot_cancel_token_reservation()`. The private token ledger stores mode, token estimates and timestamps only, never prompts or replies. These token-budget RPCs are part of the connected project's deployed schema.

Owner-only `nova_copilot_generate_refill_code()` accepts 10,000, 25,000, 50,000 or 100,000 token refills. Caelvyr creates a random one-use code and submits only its SHA-256 hash; users redeem through `nova_copilot_redeem_refill_code()`. The private balance is consumed automatically when a user's five-hour or weekly limit would otherwise block a request. This release uses the refill RPCs already deployed to the connected Supabase project.

The older verified-email owner allowlist remains supported. Its table is intentionally empty in the public source repository.

To grant an existing verified account unlimited use by email, add the address directly in the Supabase SQL editor, replacing the placeholder below with the account email:

```sql
insert into nova_copilot_private.nova_copilot_owners (email)
values (lower(btrim('OWNER_EMAIL_CONFIGURED_PRIVATELY')))
on conflict (email) do nothing;
```

Do not commit the real owner email to the public repository. The database schema and RLS keep this table inaccessible to client accounts; authenticated quota RPCs check it server-side.

## Caelvyr Cloud plans

Alipay 即刻收 offers one calendar month without automatic renewal. Prices are in Chinese yuan. Checkout defaults to off. Client metadata, chat request headers and prompt text cannot grant plans.

| Plan | CNY | Mac and web 5h / 7d | Legacy weighted 5h / 7d |
|---|---:|---|---|
| Free | 0 | 100,000 / 250,000 | 120,000 / 600,000 |
| Plus | 1 | 200,000 / 500,000 | 240,000 / 1,200,000 |
| Pro | 10 | No cap / 2,500,000 | No cap / 6,000,000 |
| Owner | — | Unlimited | Unlimited |

The two pre-existing usage ledgers use different units and remain separate. A single entitlement follows the account. Rapid, Precision and Agent weights are unchanged. Pro refills apply only to weekly overages. The short request limit still applies on all plans. The server returns the active plan and expiry on each usage refresh and checks eligibility on each reservation. Expired purchases fall back to Free. Changing plans never clears usage.

### Jikeshou direct payments

Follow the [merchant setup and testing guide](../docs/JIKESHOU.md). The gateway calls caelvyr_billing with a signed user session and a dedicated server credential. The private function checks the credential against a stored verifier and takes the buyer from auth.uid(). A credential-only health check returns no user information. The app does not need a service-role key. Checkout attempts and verified entitlement dates are stored separately. The original caelvyr_apply_paid_order RPC is for legacy 720-hour receipts only. Never call it for Alipay. Both ledgers use the same plan resolver. A signed Alipay decision governs paid access even if the product is no longer for sale.
