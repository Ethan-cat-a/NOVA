<!-- sparkle-sign-warning:
IMPORTANT: This file was signed by Sparkle. Any modifications to this file requires updating signatures in appcasts that reference this file! This will involve re-running generate_appcast or sign_update.
-->
# Caelvyr for macOS 2.17.0

## Voice follow-ups in Ask Caelvyr

- Added a compact follow-up field to the answer bubble with text input, one-tap dictation and an explicit **Ask** button.
- Requests microphone and speech-recognition access only after you tap the microphone.
- Prefers on-device speech recognition when macOS supports it for the current language. Otherwise, Apple may process audio online.
- Keeps the transcript editable in the bubble. It is sent to your selected AI provider only after you review it and tap **Ask**.
- Stops recording when you tap the microphone again or after 55 seconds.

## Release details

- Marketing version: 2.17.0
- Build number: 69
- Minimum supported macOS: 13
- Universal app for Apple silicon and Intel
- The app is ad-hoc signed and not notarized; macOS may ask for approval on first launch.
