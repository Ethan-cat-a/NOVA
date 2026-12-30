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

Checkout is disabled pending payment provider setup. Prices are in Chinese yuan for 30 days without automatic renewal. The private purchase ledger determines entitlements. Client metadata, chat request headers and prompt text cannot grant plans.

| Plan | CNY | Mac and web 5h / 7d | Legacy weighted 5h / 7d |
|---|---:|---|---|
| Free | 0 | 100,000 / 250,000 | 120,000 / 600,000 |
| Plus | 1 | 200,000 / 500,000 | 240,000 / 1,200,000 |
| Pro | 10 | No cap / 2,500,000 | No cap / 6,000,000 |
| Owner | — | Unlimited | Unlimited |

The two pre-existing usage ledgers use different units and remain separate. A single entitlement follows the account. Rapid, Precision and Agent weights are unchanged. Pro refills apply only to weekly overages. The short request limit still applies on all plans. The server returns the active plan and expiry on each usage refresh and checks eligibility on each reservation. Expired purchases fall back to Free. Changing plans never clears usage.

### Payment integration still required

- Create the order server-side for a permanent signed-in account. Reject purchases for guests and discourage purchases by unlimited owners. Check for an active different tier before taking payment. A same-tier renewal adds 720 hours after the current expiry. Switching tiers requires waiting for expiry.
- Verify the provider signature, merchant, settlement state, exact CNY amount and matching server order on the backend. Use a stable provider payment identifier across duplicate events. Never grant access from a redirect or a client claim.
- Call the service-role-only RPC **caelvyr_apply_paid_order** with p_user_id, p_provider, p_payment_id, p_plan, p_amount_fen and p_currency. Plus requires 100 fen and Pro requires 1,000 fen. Only CNY is accepted. Repeating a receipt on the same account and tier returns applied=false without extending entitlement. A conflicting receipt fails. Keep service credentials off devices.
- Define provider-specific refund, dispute and reconciliation handling before enabling checkout. Never store card details in the plan ledger.

The purchase table has RLS and intentionally has no client policies. The trusted RPC is the only application write path. The migration updates the existing cloud RPCs on projects with the token ledger. A database with only the legacy migrations does not have the cloud ledger or refill RPCs. Run the [plan checks](../tests/supabase/cloud_plans.sql) in a disposable database with both ledgers.
