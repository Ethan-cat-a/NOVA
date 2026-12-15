# Caelvyr for macOS 2.10.0

Connect Caelvyr directly to the model provider you choose, or use a local Ollama server.

- Keeps Caelvyr Cloud as the default, and adds OpenRouter, OpenAI-compatible custom endpoints, and Ollama (Local).
- Sends direct-provider prompts to the selected endpoint rather than the Caelvyr V8 server. Cloud quotas and refill credits do not apply; hosted providers may charge your account.
- Stores separate provider keys in macOS Keychain. Ollama works without a key, and custom endpoints must use HTTPS except localhost.
- Streams OpenAI-compatible chat completions and adds **Test Connection** in Preferences.
- Uses the selected model ID for Rapid, Precision and Agent. Caelvyr Cloud-only server plugins are unavailable in direct mode.
- Shows a compact provider badge in place of the Cloud usage meter while a direct provider is selected.
- Bumps the Mac marketing version to 2.10.0 and build number to 62.

The app is ad-hoc signed and not notarized with an Apple Developer ID. macOS may ask you to approve it the first time you open it.
