# Caelvyr account limits and owner access

The migrations create private owner and usage tables, guest authorization, and one-time owner-code redemption. The code table stores only a SHA-256 hash; the plaintext code is provisioned privately and must never be committed to the public repository.

For guest profiles, enable **Allow anonymous sign-ins** in the Supabase dashboard under **Authentication → Sign In / Providers**. Supabase guest users receive the `authenticated` role and an `is_anonymous` claim. A guest profile is not recoverable after its local session data is cleared, so the 25-message daily allowance is per profile rather than per person. See [Supabase Anonymous Sign-Ins](https://supabase.com/docs/guides/auth/auth-anonymous).

The regular allowance is 25 credits per UTC day, one per authorized chat request, with a 10-per-minute rate limit. Owner profiles have unlimited daily credits and a 30-per-minute rate limit. The gateway and the official Mac app call `nova_copilot_authorize_chat()` before chat requests. The Mac app still streams through the original NOVA V8 API; this quota check covers the official app flow and does not protect direct clients that bypass the app unless the V8 service also validates the authorization.

`nova_copilot_credit_status()` returns the authenticated profile’s balance and next UTC reset without incrementing usage. It is defined in `20261214081041_caelvyr_credit_status.sql` and may be called only by `authenticated` users. The migration is applied to Caelvyr’s production project; apply it to any other Supabase environment before expecting a verified startup balance.

The older verified-email owner allowlist remains supported. Its table is intentionally empty in the public source repository.

To grant an existing verified account unlimited daily use by email, add the address directly in the Supabase SQL editor, replacing the placeholder below with the account email:

```sql
insert into nova_copilot_private.nova_copilot_owners (email)
values (lower(btrim('OWNER_EMAIL_CONFIGURED_PRIVATELY')))
on conflict (email) do nothing;
```

Do not commit the real owner email to the public repository. The database schema and RLS keep this table inaccessible to client accounts; the gateway's authenticated quota RPC reads it server-side.
