# Caelvyr for macOS 2.5.0

- Replaces the daily message allowance with rolling 5-hour and 7-day token-use limits.
- Shows usage as percentages in the compact header and account panel; exact token counts and remaining balances stay hidden.
- Weights model usage by mode: Rapid 1×, Precision 1.5× and Agent 2×. Longer prompts and replies use more of each window.
- Estimates NOVA V8 token usage from text length because the current stream API does not report token counts.
- Automatically creates a private guest session when someone sends their first message; sign-in remains optional.
- Checks the quota service before every message. If Supabase is unavailable, it pauses the request instead of sending unmetered usage.
- Keeps owner profiles unlimited and refunds reservations when a request fails or is stopped.
- Gives the owner card a soft white-tinted background, a glowing purple infinity meter, and an animated lightning bolt.
- Stores only model, estimated token counts and timing in the private quota ledger; prompts and replies are not stored there.
- Adds 120,000 weighted tokens per rolling 5 hours and 600,000 per rolling 7 days, plus request-rate protection.
- Bumps the Mac marketing version to 2.5.0 and build number to 56.
