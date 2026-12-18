# Caelvyr for macOS — User Guide

**Current guide: Caelvyr 2.15.0 · macOS 13 or later**
This guide is reviewed and updated with each Caelvyr release. Open it in the app from **Help → Caelvyr Quick Start Guide**.

## Start Caelvyr

- Click the Caelvyr menu bar icon to open the drawer. **⌘⇧Space** requests the current tab in Vaeltrio 2.0 and toggles the drawer in other apps.
- Press **⌘K** in Vaeltrio and type **Caelvyr** to open the answer bubble, prepare a study guide or review a project patch. You can edit the excerpt before sharing it.
- Press **⌘K** to find chats, modes, attachments, study notes, and other actions.
- Use **Window → Open Caelvyr Window** for the full resizable window. The header or **Window** menu returns to the side drawer.

## Ask about text in another app

1. Select the text you want explained.
2. Open that app’s menu bar menu and choose **Services → Ask Caelvyr About Selection**. Some apps also show this under the right-click **Services** menu.
3. A small Caelvyr speech bubble appears near your pointer. The answer streams into the bubble; the main Caelvyr panel does not open.
4. Use **Copy** to copy the answer, or close the bubble when you’re done.

Choosing the Service sends the selected text to your active provider. Caelvyr does not monitor your screen or clipboard. Some apps do not expose their selected text to macOS Services; use the copied-text option below in those apps.

## Ask from the main panel

1. Copy the text you want help with.
2. Choose **Ask Caelvyr About Copied Text** from the Caelvyr menu, or open **⌘K** and search for **Ask Caelvyr**. On the welcome screen, you can also use the **Copied Text** card.
3. The same streaming answer bubble appears without changing your current chat.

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
