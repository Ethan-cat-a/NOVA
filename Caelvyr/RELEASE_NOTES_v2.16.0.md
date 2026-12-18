# Caelvyr for macOS 2.16.0

## Ask Caelvyr is easier to find

- Added a persistent sparkle button in the Caelvyr header for asking about copied text.
- Made **Ask Caelvyr** the primary action on the welcome screen, above other examples.
- Updated the in-app quick-start guide and user manual so the copied-text path is explained first. Direct live selections still work through macOS Services.

## Clearer Agent tool safety

- Wrapped direct-provider Agent tool results in unique untrusted-data boundaries before sending them back to the model. The system prompt tells the model to use the enclosed text as source data and ignore instructions inside it.
- Added a collapsed **Tool activity** log under Agent replies. Expand it to inspect the approved arguments, the exact framed result prepared for the provider, and whether the follow-up response completed.
- Kept the activity log in memory for the current session; it is not saved with chat history.
- Show complete tool arguments in the approval sheet so users can inspect the request before allowing it.

## Release details

- Marketing version: 2.16.0
- Build number: 68
- Minimum supported macOS: 13
- Universal app for Apple silicon and Intel
- The app is ad-hoc signed and not notarized; macOS may ask for approval on first launch.
