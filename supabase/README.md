# Caelvyr account limits and owner access

The migrations create private owner and usage tables, guest authorization, and one-time owner-code redemption. The owner-code table stores only a SHA-256 hash; the plaintext code is provisioned privately and must never be committed to the public repository.

For guest profiles, enable **Allow anonymous sign-ins** in the Supabase dashboard under **Authentication → Sign In / Providers**. The Mac and Windows apps create an anonymous profile on the first chat request, without asking the user to register. Supabase guest users receive the `authenticated` role and an `is_anonymous` claim. A guest profile is not recoverable after its local session data is cleared, so its usage history is per profile. See [Supabase Anonymous Sign-Ins](https://supabase.com/docs/guides/auth/auth-anonymous).

The 2.5.0/1.9.0 allowance is 120,000 weighted tokens in a rolling 5-hour window and 600,000 in a rolling 7-day window, with a 10-per-minute request limit. Model weights are Rapid 1×, Precision 1.5×, and Agent 2×. Owner profiles bypass the rolling caps and retain a 30-per-minute anti-spam limit. The official Mac and Windows apps reserve usage before calling the original NOVA V8 API and settle it when streaming completes. Since NOVA V8 does not return token counts, both apps estimate usage from text length. The client apps enforce the per-profile limits through authenticated quota RPCs; direct callers of NOVA V8 that bypass those RPCs are outside this ledger.

`nova_copilot_credit_status()` returns only percentages and next rolling expiry timestamps; exact token totals are not exposed to clients. Its new definition and the request reservation/settlement functions are in `20261214104219_caelvyr_weighted_rolling_usage.sql`. The private usage table stores model identifiers, token estimates and timestamps only, never prompts or replies. Apply this migration to each Supabase environment before the 2.5.0 app can authorize chat.

The older verified-email owner allowlist remains supported. Its table is intentionally empty in the public source repository.

To grant an existing verified account unlimited use by email, add the address directly in the Supabase SQL editor, replacing the placeholder below with the account email:

```sql
insert into nova_copilot_private.nova_copilot_owners (email)
values (lower(btrim('OWNER_EMAIL_CONFIGURED_PRIVATELY')))
on conflict (email) do nothing;
```

Do not commit the real owner email to the public repository. The database schema and RLS keep this table inaccessible to client accounts; authenticated quota RPCs check it server-side.
