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
