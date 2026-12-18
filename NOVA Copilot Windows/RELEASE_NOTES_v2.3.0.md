# Caelvyr for Windows 2.3.0

## Agent tools with approval

With a direct provider selected (OpenRouter, OpenAI-compatible or Ollama), Coding mode can request a safe calculation, search text attached to the current chat, or read public GitHub data.

Before a tool runs, Caelvyr shows its name, purpose and exact request details. Choose **Allow once**, **Allow in this chat**, or **Deny**. Chat approvals apply only to that tool in that chat and are not saved between launches.

Tools cannot run shell commands, change files, access private GitHub repositories or write to GitHub. Project edits still use the reviewed per-file patch flow. The selected model must support tool calls; extra tool rounds may add provider usage or charges.

## Release details

- Version: 2.3.0
- Platform: Windows 10 and Windows 11
- Distributed as a standalone executable; Python is not required to run it.
