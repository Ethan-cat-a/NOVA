# Caelvyr for Windows 1.9.0

- Replaces daily message credits with model-weighted rolling usage windows.
- Shows only usage percentages for the last 5 hours and 7 days; the exact remaining token balance is never shown.
- Counts Rapid at 1×, Precision at 1.5×, and Coding, Word Doc, and CS Agent at 2×.
- Adds a compact usage indicator in the header and detailed progress bars with rolling expiry times in Account.
- Estimates tokens from the submitted text because NOVA V8 does not return token counts.
- Reserves usage before each request, refunds failed or stopped requests, and refreshes the meter after the response.
- Keeps the owner profile unlimited and preserves the existing NOVA V8 chat endpoint and Windows profile data.
- Adds a white-tinted owner card with a glowing purple unlimited meter and animated lightning bolt.
- Requires the matching Supabase rolling usage migration to be applied before distributing this version.
- Bumps the Windows source version to 1.9.0.
