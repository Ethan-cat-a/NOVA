# Windows Changelog

## 2.3.0

- Adds approval-gated direct-provider Agent tools for local calculations, attached-document search, and read-only public GitHub lookups.
- Shows the tool name and exact arguments before running it; approval can be granted once or for that tool in the current chat.
- Keeps tool access read-only and denies shell execution, file changes, private GitHub access, and GitHub writes.
- Bumps the standalone Windows version to 2.3.0.

## 2.2.0

- Adds separate model IDs for Rapid, Precision and Agent with OpenRouter, OpenAI-compatible providers, and Ollama.
- Carries the existing shared model ID into each mode and uses Rapid when Precision or Agent is blank.
- Routes Coding and Word Doc requests through the Agent model.
- Bumps the standalone Windows version to 2.2.0.

## 2.1.0

- Discovers installed Ollama models from the local `/api/tags` endpoint and offers a refreshable, editable model picker.
- Keeps manual model entry available when discovery fails or an Ollama model is not listed.
- Changes the Windows chat canvas and message input to pure white.
- Bumps the standalone Windows version to 2.1.0.

## 2.0.0

- Adds provider selection for Caelvyr Cloud, OpenRouter, OpenAI-compatible custom endpoints, and local Ollama while keeping Caelvyr Cloud as the default.
- Protects separate per-provider API keys with Windows DPAPI and sends BYOK/Ollama chat directly to the selected endpoint.
- Adds OpenAI-compatible SSE streaming and a connection check; direct providers bypass Caelvyr Cloud quotas and refill credits.
- Replaces the Cloud usage meter with a BYOK or Local badge and explains that Cloud-only agent plugins are unavailable on direct providers.
- Keeps the selected model for Rapid, Precision, and Agent modes; per-mode routing is planned separately.
- Bumps the standalone Windows version to 2.0.0.

## 1.9.0

- Adds model-weighted usage estimates for Rapid, Precision, Coding, Word Doc, and CS Agent modes.
- Replaces the daily message counter with rolling 5-hour and 7-day usage windows.
- Shows percentage meters and gradual expiry times without exposing an exact remaining balance.
- Reserves usage before chat requests and refunds failed or stopped requests.
- Keeps the owner profile unlimited and retains the NOVA V8 chat route.
- Adds a white-tinted owner card with a glowing purple meter and animated lightning bolt.

## 1.8.0

- Rebrands NOVA Copilot as Caelvyr on Windows.
- Adds a command palette, per-app mode defaults, monitor-aware placement, and reviewed code patches.
- Creates a guest profile automatically and keeps sign-in optional.
