# Caelvyr for macOS 2.15.0

## Agent tools with approval

With a direct provider selected (OpenRouter, OpenAI-compatible or Ollama), Caelvyr Agent can request a calculation, search text attached to the current chat, read public GitHub data, search Google in Chrome, or read the active Chrome page.

Before a tool runs, Caelvyr shows its name, purpose and exact request details. Choose **Allow once**, **Allow in this chat**, or **Deny**. Chat approvals apply only to that tool in that chat and are not saved between launches. Chrome page and Google results text are returned to your selected AI provider only after approval. Chrome page reading requires **View → Developer → Allow JavaScript from Apple Events** in Chrome.

Tools cannot run shell commands, change files, access private GitHub repositories or write to GitHub. Project edits still use the reviewed per-file patch flow. The selected model must support tool calls; extra tool rounds may add provider usage or charges.

## Release details

- Marketing version: 2.15.0
- Build number: 67
- Minimum supported macOS: 13
- Universal app for Apple silicon and Intel
- The app is ad-hoc signed and not notarized; macOS may ask for approval on first launch.
