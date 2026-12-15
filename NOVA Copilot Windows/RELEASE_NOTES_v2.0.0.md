# Caelvyr for Windows 2.0.0

- Adds **More → AI Provider** settings for Caelvyr Cloud, OpenRouter (BYOK), OpenAI-compatible custom endpoints, and local Ollama.
- Stores separate hosted-provider keys encrypted with Windows DPAPI. Keys are not sent to Caelvyr Cloud.
- Streams OpenAI-compatible chat completions directly from the selected provider and adds **Test Connection**.
- Uses one selected model ID across Rapid, Precision, and Agent. Separate models per mode are not part of this release.
- Shows a BYOK or Local badge instead of Caelvyr Cloud usage meters when a direct provider is active.
- Direct providers bypass Caelvyr Cloud quotas and refill credits; hosted providers may charge for API usage. Caelvyr Cloud remains the default.
- Builds a standalone Windows executable that runs without Python or ZIP extraction.
- Bumps the Windows app version to 2.0.0.

## Install

Download and open `Caelvyr-Windows-2.0.0.exe` from this release. The app is unsigned, so Windows SmartScreen may show a warning. Only run the file if it came from the official Caelvyr GitHub release.
