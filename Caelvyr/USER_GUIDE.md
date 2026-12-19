# Caelvyr for macOS — User Guide

**Current guide: Caelvyr 2.17.0 · macOS 13 or later**
This guide is reviewed and updated with each Caelvyr release. Open it in the app from **Help → Caelvyr Quick Start Guide**.

## Start Caelvyr

- Click the Caelvyr menu bar icon to open the drawer. **⌘⇧Space** requests the current tab in Vaeltrio 2.0 and toggles the drawer in other apps.
- Press **⌘K** in Vaeltrio and type **Caelvyr** to open the answer bubble, prepare a study guide or review a project patch. You can edit the excerpt before sharing it.
- Press **⌘K** to find chats, modes, attachments, study notes, and other actions.
- Use **Window → Open Caelvyr Window** for the full resizable window. The header or **Window** menu returns to the side drawer.

## Ask Caelvyr first

1. Copy a passage or question in any app.
2. Click the sparkle button in the Caelvyr header, or use the large **Ask Caelvyr** button on the welcome screen. You can also find the action with **⌘K**.
3. A small Caelvyr speech bubble streams the answer without changing your current chat.

## Ask about a live selection

1. Select the text you want explained.
2. In the source app’s menu bar, choose **Services → Ask Caelvyr About Selection**. Some apps also show this under the right-click **Services** menu.
3. A small Caelvyr speech bubble appears near your pointer and streams the answer.

When the first answer finishes, type a follow-up in the bubble or tap its microphone to dictate one. On first use, allow microphone and speech-recognition access. Review the editable transcript and tap **Ask** to send it with the selected text to your chosen AI provider. Caelvyr uses on-device recognition when the current language supports it; otherwise Apple may process the audio online. Stop recording with the mic button; dictation also stops automatically after 55 seconds.

Choosing the Service sends the selected text to your active provider. Caelvyr does not monitor your screen or clipboard. If an app does not expose its selection to Services, copy the passage and use the sparkle button in Caelvyr.

The **…** menu also has this action. **Summarize** and **Rewrite** remain available when you want to review a clipboard action before sending it.

## Choose a response mode

- **Caelvyr Rapid** gives quick, direct replies.
- **Caelvyr Precision** takes more care with complex questions.
- **Caelvyr Agent** is for coding, documents, and tools in the main chat.

The selected mode also guides quick answers in the speech bubble. The bubble has no computer tools; it uses only the text you selected or copied.

## Choose an AI provider

Open **Caelvyr → Preferences → AI Provider**. Caelvyr Cloud is the default. You can also set up OpenRouter, an OpenAI-compatible endpoint, or local Ollama. For a direct provider, choose separate model IDs for **Rapid**, **Precision**, and **Agent**; Word Doc requests use Agent. Leave Precision or Agent blank to reuse the Rapid model. Existing shared model settings are carried into all three fields. Hosted providers may bill you for their API usage. Provider keys are stored in macOS Keychain, and direct requests go to the provider you configured.

## Let Agent use tools

With a direct provider selected, choose **Caelvyr Agent** and ask a question that needs a calculation, an attached-file search, public GitHub information, Google Search, or the current Chrome page. The selected model must support function/tool calls.

Before a tool runs, Caelvyr shows its name and exact request details. Choose **Allow once**, **Allow in this chat**, or **Deny**. A chat approval only applies to that specific tool in that chat; it resets when you start another chat, clear the current chat, or quit Caelvyr. Chrome searches and page text are sent to your configured AI provider only after approval. macOS may ask you to allow Caelvyr to control Google Chrome. To let Caelvyr read Chrome page text, enable **View → Developer → Allow JavaScript from Apple Events** in Chrome.

After a tool request, expand **Tool activity** under Caelvyr’s reply to inspect the approved arguments and the exact untrusted-data block prepared for your provider. The log also shows whether the provider returned a follow-up response. It stays in memory for the current session and is not saved with chat history.

Agent tools do not run shell commands or edit files. GitHub access is read-only and limited to public data. Project changes still require a reviewed diff and per-file approval.

## Documents and study notes

- Use the paperclip to attach a PDF, Word document, image, or supported text file. Review extracted text before sending it.
- Enable **My Documents** only for a message when you want Caelvyr to search folders you selected.
- Use **Create study notes** to make an editable guide, then save it as `.docx` or `.pdf`.

## Updates and help

- Choose **Caelvyr → Check for Updates…** to check immediately. Caelvyr also checks automatically.
- The update prompt includes release information before you choose to install.
- Open this guide from **Help → Caelvyr Quick Start Guide** or the first-run tip. Version-specific changes are listed in the [release notes](https://github.com/Ethan-cat-a/NOVA/releases).

## Privacy and control

Caelvyr sends selected or copied text only after you choose the corresponding action. The text goes to Caelvyr Cloud, your configured hosted provider, or your local Ollama endpoint. The answer bubble is temporary and does not add the request to your saved chat history. The bubble can copy its answer to your clipboard when you choose **Copy**.
