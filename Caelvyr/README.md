<div align="center">
  <img src="Assets.xcassets/AppIcon.appiconset/icon_512x512.png" width="88" height="88" alt="Caelvyr app icon" />
  <h1>Caelvyr for macOS</h1>
  <p>by Cometbound</p>
  <p><strong>Your AI copilot. One shortcut away.</strong></p>
  <p><img alt="macOS source" src="https://img.shields.io/badge/source-5.1.6-7C3AED?style=flat-square&logo=apple&logoColor=white" /> <img alt="macOS 13+" src="https://img.shields.io/badge/platform-macOS%2013%2B-526B91?style=flat-square" /></p>
  <p>Caelvyr 5.1.6 · Compare plans from the chat header and check Alipay orders in History.</p>
  <p><a href="RELEASE_NOTES_v5.1.6.md">Read the 5.1.6 release notes</a> · <a href="USER_GUIDE.md#orbit">Orbit guide</a> · <a href="USER_GUIDE.md#quick-capture">Quick Capture guide</a></p>
  <p><a href="https://github.com/Ethan-cat-a/NOVA/releases/download/v5.1.6/Caelvyr-5.1.6.dmg"><strong>↓ Download Caelvyr for Mac · 5.1.6 DMG</strong></a></p>
</div>

<div align="center">
  <h2>Quick Actions on Mac</h2>
  <p>Highlight text and press <kbd>⌃</kbd> + <kbd>⇧</kbd> + <kbd>Space</kbd>. Caelvyr suggests actions for the text you selected.</p>
  <a href="../docs/images/caelvyr-quick-actions.png">
    <img src="../docs/images/caelvyr-quick-actions.png" width="412" alt="Caelvyr suggests Reply for an email, Debug for an error and Explain for a passage. A sample rewrite shows Replace, Save to chat and Copy." />
  </a>
  <p><sub>Three examples of the same toolbar and a draft you can review before replacing the original.</sub></p>
</div>

---

## Built for your Mac

A native Swift / AppKit assistant with a draggable side drawer and a resizable window that supports macOS full screen. The full window adds searchable local chats, previews, rename/delete actions, and quick access to project, document and app tools. Switch layouts from the header or Window menu. Open Caelvyr from the menu bar or with **⌘ + ⇧ + Space**.

## Features

| **Stay in your flow** | **Choose how to think** | **Keep control** |
| --- | --- | --- |
| Avatar eyes in the menu bar and a single drawer window with a built-in grip that stays visible at the right edge. | Caelvyr Rapid, Caelvyr Precision and Caelvyr Agent for coding, Word documents and tools. | Review text extracted from screenshots, images, PDFs, code projects, selected text or a Chrome page before sending it to Caelvyr. |

- Streaming responses stay in view while you’re at the bottom; use **Latest** to return after scrolling up.
- Auto-scroll updates are coalesced during streaming, and the tucked drawer remembers its vertical placement for each display.
- Retry a failed reply without losing the next message draft you’re writing.
- Copy confirmations are brief, so they don’t crowd the panel.
- Highlight text in a compatible app and choose **Services → Ask Caelvyr About Selection** to open Quick Actions without Accessibility. The **⌃⇧Space** shortcut also supports reviewed plain-text replacements in compatible fields with existing Accessibility permission. Ask about copied text from the welcome card, app menu, overflow menu or **⌘K**.
- Open **Preferences → Quick Actions → Customize** to make prompts and pin favorites. Optional **Control–Shift–1** through **Control–Shift–9** shortcuts send the current selection directly to the saved provider. Use **⌃⇧Space** to preview first.
- Choose **Create study notes** after reviewing selected text, screenshots, PDFs or documents. Caelvyr prepares the prompt and attaches only the reviewed source; it waits for you to submit.
- Recent conversations to pick up where you left off.
- Search local conversation titles and messages, rename useful chats, and delete old ones.
- Completed answers format headings, lists, quotes and code blocks; hover over a code block to copy it.
- Optional Launch at Login and Keep on Top.
- Choose separate model IDs for Rapid, Precision and Agent with OpenRouter, OpenAI-compatible providers, and Ollama. Word Doc requests use the Agent model; blank Precision or Agent fields inherit Rapid.
- [Analyze photos and videos](USER_GUIDE.md#photos-and-videos) from the paperclip menu. Preview the photo or sampled frames before sending to a vision model.
- Text extraction for up to five context items total—images, PDFs, Word documents or screen captures—runs locally. Review each item before sending; Caelvyr receives only the text you approve, not the original files.
- Completed replies to file-based questions can show a collapsed source-details row with the supplied filenames and PDF pages; Caelvyr is asked to cite only details present in the extracted text.
- Add folders once, then enable **My Documents** for a single request. Caelvyr searches PDFs, Word, RTF, Markdown, text and common source-code files locally and sends at most four relevant excerpts only for that request.
- CS Agent combines coding help, Word document creation/filling and Agent tools. Existing chats in Coding, Word Doc and Agent modes migrate to CS Agent.
- **Project patches** let you choose a folder, inspect and select up to 12 supported source files, and ask CS Agent for a unified diff. Caelvyr validates the patch against the exact files it read, then shows per-file diffs and requires a separate confirmation before applying. It saves backups first, rejects stale or out-of-scope edits, and does not run commands, builds, or tests.
- **Git status** can include a read-only summary for a selected repository when you opt in for a message. No file contents are read by Git; My Documents search remains a separate opt-in.
- **Google Chrome** can open a Google Search for your question or share the current page after macOS access is allowed. Caelvyr extracts the page text locally and shows a preview; only the reviewed text is sent when you submit your message.
- The CS Agent apps menu opens a selected project in Xcode or Microsoft Word. Allowlisted server plugins provide calculator, selected-document search and read-only public GitHub lookups. Project files can change only through the reviewed patch flow and after per-file approval; Caelvyr does not run arbitrary commands, commit/push changes or install third-party plugins.
- CS Agent can search public GitHub repositories and read public files, issues and pull requests. Access is read-only and does not reach private repositories.
- Google Search remains a free, explicit handoff to Chrome; Caelvyr does not invoke a paid hosted web-search service.
- CS Agent text now streams as the gateway receives it. Batched display updates, periodic history saves and live system-colored text reduce typing lag, scrolling churn and the brief white-text flash.
- Shows 5-hour and 7-day usage percentages, with model-weighted estimates and reset details. It never displays an exact remaining token balance. The owner card has a glowing purple infinity meter and animated lightning on a soft white-tinted surface.
- The owner can generate one-use refill codes in four sizes and copy them to friends. Redeemed tokens are used automatically if a five-hour or weekly limit would block a request.
- Without the per-message **My Documents** option, no text from the saved folders is sent. Document contents are not added to saved chat history.
- In project-patch mode, only the checked source files are sent to Caelvyr. Local backups are stored in Application Support before the separately confirmed patch is applied.
- Screen and window capture uses the macOS 14+ system picker; image and PDF import works on macOS 13+.
- Import `.docx` or `.doc` files for text context. In CS Agent, choose **Make next reply a Word file** to create or fill a document, then review, edit and save the result as `.docx` or `.pdf`.
- New Word exports format headings, lists, bold, italics and code blocks. Existing page layouts, tables and images are not retained. One Word source and up to four reference files can be used per request.
- Completed-answer actions appear on hover; Copy remains available to assistive technologies.
- The panel follows macOS light and dark appearance.
- Checks server authorization before chat and pauses requests if the usage service is unavailable. A one-time owner code activates the unlimited-use owner profile.
- Guest usage is attached to a device profile. Clearing Caelvyr’s saved app data can create a new profile and allowance.

## Install

1. [Download Caelvyr for Mac 5.1.6](https://github.com/Ethan-cat-a/NOVA/releases/download/v5.1.6/Caelvyr-5.1.6.dmg).
2. Open the disk image and drag **Caelvyr.app** onto the **Applications** shortcut.
3. Eject the disk image and launch Caelvyr from Applications.

Requires **macOS 13 or later**. The universal build supports Apple silicon and Intel Macs.

> **Upgrade:** Users on 1.2.0, 1.3.0 or 1.3.1 need to install 1.3.2 manually once. Users on 1.6.7 or 1.6.8 should install the 1.8.0 DMG manually once; their updater cannot install the Sparkle fix. Users on 1.6.9 and later can use the in-app updater.

> **First launch:** These free builds are ad-hoc signed, not signed with an Apple Developer ID, and not notarized. If macOS blocks one, Control-click its app in Applications, choose **Open**, then confirm **Open**. Only install apps from a source you trust.

## Privacy

- No provider key is embedded in the app. Caelvyr Cloud uses the V8 endpoint; BYOK and Ollama requests go directly to the selected endpoint, with hosted-provider keys stored in Keychain. Direct mode bypasses Cloud usage limits and Cloud-only agent plugins.
- The Supabase publishable key is used for account authentication, usage checks and refill-code actions; access and refresh tokens are stored in macOS Keychain. Reading usage percentages does not consume usage; sending a chat request reserves weighted usage. The owner’s refill code is generated locally and only its SHA-256 hash is sent to Supabase.
- Chat history stays on your Mac.
- The document library stores folder access bookmarks on your Mac. Searching and text extraction run locally; only opted-in excerpts are included in that message to Caelvyr.
- Git summaries are read-only and included only when selected for a single message. Chrome page text is extracted only after you choose to share the active tab and review its preview.
- Orbit stores task prompts, excerpts and results locally until you delete each task. Check the destination before sending. Scheduled folder reports stay on your Mac.
- Quick Capture lists calendars or reminder lists with permission. Items you confirm can sync or be shared through the account you choose.
- Clipboard actions read text on request. Smart Clipboard can also keep recent clips in memory for up to 24 hours if enabled. Pins stay in this Mac’s Keychain until removed.

Google sign-in uses Supabase Auth and a system browser. The first project setup requires Google OAuth credentials and the app callback URL in Supabase; see the [setup guide](../GOOGLE_SIGN_IN_SETUP.md). The Google client secret stays in Supabase and is never included in the app.

## Build from source

1. Open `Caelvyr.xcodeproj` in Xcode.
2. Select the **Caelvyr** scheme and **My Mac** as the destination.
3. Choose a signing team under **Signing & Capabilities**, then build with **⌘B** or run with **⌘R**.

To create the ad-hoc signed release package, run `scripts/package-macos-release.sh <output-directory>`. It deliberately leaves the app outside Hardened Runtime library validation because this distribution has no Developer ID Team ID; Sparkle's nested helpers keep their own signatures.

Primary API: `https://nova-v8.vercel.app/api/chat` · chat does not require a Supabase guest session.

---

Looking for the Windows edition? See [Caelvyr for Windows](../NOVA%20Copilot%20Windows/README.md).
