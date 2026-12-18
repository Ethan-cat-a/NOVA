<div align="center">
  <img src="https://raw.githubusercontent.com/Ethan-cat-a/NOVA/main/NOVA%20Copilot/Assets.xcassets/AppIcon.appiconset/icon_512x512.png" width="88" height="88" alt="Caelvyr app icon" />
  <h1>Caelvyr for Windows</h1>
  <p><strong>Your AI copilot on Windows 10 and 11.</strong></p>
  <p><img alt="Windows source version" src="https://img.shields.io/badge/source-2.3.0-2857C5?style=flat-square&logo=windows&logoColor=white" /></p>
  <p>Standalone Windows edition · Python / Tkinter · Caelvyr AI service</p>
  <p>The 2.3.0 source adds approval-gated Agent tools for direct providers.</p>
  <p><a href="RELEASE_NOTES_v2.3.0.md">Read the Caelvyr 2.3.0 release notes</a></p>
</div>

---

## Download

Download the [Caelvyr for Windows 2.2.0 executable](https://github.com/Ethan-cat-a/NOVA/releases/download/windows-v2.2.0/Caelvyr-Windows-2.2.0.exe). It runs without Python or ZIP extraction.

Windows SmartScreen may warn because this free build is unsigned. Choose **More info → Run anyway** only if you downloaded the EXE from the official Caelvyr repository release.

## Features

- Floating panel, right-edge launcher, system tray and **Ctrl + Shift + Space** shortcut.
- Fast, Hard Thinker and Coding modes, with streamed replies, a visible thinking/writing status and a labeled Stop button.
- Copy completed replies and try the latest reply again in its original mode.
- **Word Doc** mode to draft a document or fill an attached `.docx`; review and edit the result before saving a new `.docx`.
- Choose a clean Word export style: Clean, Report, Study guide or Meeting notes. Review and edit the draft before saving; the original document's layout is not copied.
- Preview extracted text from `.docx` files and PDFs before sending it to Caelvyr. Only the extracted text is sent; the original file stays on this PC.
- Install a per-user **Send to Caelvyr** item in File Explorer, then select up to five supported documents or source files for a text preview before attaching them.
- Choose **Project folder (read-only)** to preview up to 12 source/project files (96 KB each, 15,000 characters total). Common environment/credential names and build/dependency folders are skipped; inspect the preview for sensitive text before attaching it.
- Explain copied PowerShell, Command Prompt or Windows Terminal errors in Coding mode. Caelvyr suggests troubleshooting steps but does not run commands.
- Open a keyboard-first command palette with **Ctrl + K**. Filter commands, move with arrow keys and run with Enter.
- Save a default Caelvyr mode for the app you opened it from. Defaults apply to new chats; Caelvyr reads only the app's executable name.
- Keep the panel and edge handle inside the active monitor's work area, away from the taskbar, and remember the panel position for each monitor.
- Ask Caelvyr for a project patch, inspect the unified diff, select each file to approve, and apply only the chosen edits. Caelvyr checks that files have not changed and saves recoverable backups first; it does not run commands or add/delete files.
- Increase or decrease text size with **Ctrl + =** and **Ctrl + -**. Use **Ctrl + Tab** and **Ctrl + Shift + Tab** to move between controls while preserving Tab's normal text-editing behavior.
- Export any reply to Word with a chosen style, edit it first, then save and open it in the default `.docx` app.
- Copy the first code block from a reply with its **Copy code** action.
- Summarize or rewrite copied text after previewing it.
- A visible **Update** button checks the latest Windows release and opens its GitHub page when you approve. Updates are downloaded and installed manually.
- Choose **More → AI Provider** to use Caelvyr Cloud, OpenRouter, an OpenAI-compatible endpoint, or local Ollama. A direct-provider request goes straight to that provider and bypasses Caelvyr Cloud usage limits.
- When Ollama is selected, discover installed models from the local `/api/tags` endpoint, refresh after installing a model, or type a model ID manually.
- Store a separate API key for each hosted provider with Windows DPAPI encryption. Ollama runs locally and does not need a key. Choose separate models for Rapid (Fast), Precision (Hard Thinker), and Agent (Coding or Word Doc); blank Precision or Agent fields use Rapid.
- In direct-provider Coding mode, approve local calculations, searches within attached documents, and public GitHub reads before they run. Approval can apply once or to that tool for the current chat. No shell commands, file edits, private GitHub access or GitHub writes are available through these tools.
- Recent conversations, local chat history, Keep on Top and optional Launch at Login.
- Replaces the daily request counter with weighted rolling 5-hour and 7-day usage. The app shows percentages and gradual expiry times, not exact remaining token counts. Its owner card has a glowing purple infinity meter, animated lightning, and a white-tinted background. A one-time owner code can activate the private unlimited-use profile.
- Guest usage is attached to a device profile. Clearing Caelvyr’s saved app data can create a new profile and allowance.
- Temporary network or refresh-service errors no longer discard a saved account session. A known expired guest refresh token is replaced automatically; an expired signed-in account asks you to sign in again.

Windows supports `.docx` files and PDFs with selectable text. Scanned PDF OCR, image OCR and screen/window capture are not available in this Windows build. Word export creates a new `.docx` with a selected heading and list style; it does not preserve the source document’s formatting, tables or images. Project-folder reading is local and read-only, and text is sent only after you review, attach and send a message. Attached excerpts remain in local chat history. Patch backups stay in `%LOCALAPPDATA%\NOVA Copilot\patch-backups` so they remain available after the rebrand.

## Build from source

The published 2.2.0 executable includes direct-provider settings, Ollama model discovery, and separate model routing for each response mode. The 2.3.0 source adds Agent tool calls with user approval. Hosted providers may bill you for API usage; Ollama runs on your PC. Direct-provider tool calls require model support for function calling.

Install Python 3.10 or newer from [python.org](https://www.python.org/downloads/windows/) and enable **Add Python to PATH** and the Python Launcher. Then run `run.bat`.

To build your own executable, run `build_windows.bat`. The script installs the project dependencies and creates `dist\Caelvyr.exe`.

## Privacy and backend

- No Caelvyr/OpenRouter model key is embedded in this Windows client.
- Chat requests go through Caelvyr’s existing gateway, which verifies the account and forwards the configured AI response.
- The Supabase publishable key is used only for account authentication; access and refresh tokens are protected with Windows DPAPI.
- Conversation history is stored locally at `%LOCALAPPDATA%\NOVA Copilot\threads.json` so existing profiles continue to load.
- Clipboard contents are read only when you choose a clipboard action.
- Word, PDF, Explorer-selected files and project-folder files are read locally; only reviewed extracted text is included when you attach it and send a message. Explorer input is limited to five files at once and 12 MB per file.

Google sign-in uses Supabase Auth in your system browser. The first project setup requires Google OAuth credentials and the loopback callback URL in Supabase; see the [setup guide](../GOOGLE_SIGN_IN_SETUP.md). The Google client secret stays in Supabase and is never included in the app.

See the [Caelvyr 2.3.0 source release notes](RELEASE_NOTES_v2.3.0.md), [2.2.0 release notes](RELEASE_NOTES_v2.2.0.md), [2.0.0 release notes](RELEASE_NOTES_v2.0.0.md), [1.9.0 release notes](RELEASE_NOTES_v1.9.0.md), [1.8.0 source notes](RELEASE_NOTES_v1.8.0.md), [1.7.0 source notes](RELEASE_NOTES_v1.7.0.md), [1.6.0 source notes](RELEASE_NOTES_v1.6.0.md), [1.5.3 release notes](RELEASE_NOTES_v1.5.3.md), [1.5.2 release notes](RELEASE_NOTES_v1.5.2.md), [1.5.1 source notes](RELEASE_NOTES_v1.5.1.md), [1.5.0 release notes](RELEASE_NOTES_v1.5.0.md) and [1.4.2 release notes](RELEASE_NOTES_v1.4.2.md).

---

[Back to platform selection](../README.md) · [macOS edition](../NOVA%20Copilot/README.md)
