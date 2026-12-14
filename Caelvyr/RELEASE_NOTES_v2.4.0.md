# Caelvyr for macOS Version 2.4.0 (2026-12-14)

- Adds a compact daily credits meter beside the mode selector and a detailed progress bar in the account panel.
- Shows the remaining balance and UTC reset time. Each sent request uses one credit; guest and regular profiles receive 25 per UTC day.
- Shows **∞** for the owner profile, with unlimited daily credits.
- Checks the server quota before sending while keeping chat on the original NOVA V8 API. If Supabase is unavailable, the meter reports that and chat remains available.
- Adds a read-only balance check, so opening the account panel does not use a credit.
- Keeps chat history and account tokens local to the Mac; the credit balance is associated with the server-side guest or signed-in profile.
- Builds a universal app for Apple silicon and Intel Macs running macOS 13 or later. The app is ad-hoc signed and not notarized.
- Bumps the Mac marketing version to 2.4.0 and build number to 55.
