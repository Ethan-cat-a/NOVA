<div align="center">
  <img src="Caelvyr/Assets.xcassets/AppIcon.appiconset/icon_512x512.png" width="112" height="112" alt="Caelvyr app icon" />
  <h1>Caelvyr AI</h1>
  <p>A desktop AI assistant for writing, coding and everyday tasks, built by <a href="https://cometbound.com/">Cometbound</a>.</p>
  <p>Ask about a passage, turn your notes into a practice quiz or work through a bug. Start in your browser or download the desktop app.</p>
  <p>
    <a href="https://caelvyr.cometbound.com/"><strong>Open Caelvyr on the web</strong></a>
    &nbsp; · &nbsp;
    <a href="https://cometbound.com/caelvyr/">Explore Caelvyr</a>
    &nbsp; · &nbsp;
    <a href="https://cometbound.com/caelvyr/#demo">Watch the 16-second Mac demo</a>
    &nbsp; · &nbsp;
    <a href="https://caelvyr.cometbound.com/guide">Read the web guide</a>
  </p>
  <p>
    <a href="https://github.com/Ethan-cat-a/NOVA/releases/download/v5.2.0/Caelvyr-5.2.0.dmg"><strong>Download Caelvyr for macOS · 5.2.0 DMG</strong></a>
    &nbsp; · &nbsp;
    <a href="https://github.com/Ethan-cat-a/NOVA/releases/download/windows-v2.3.0/Caelvyr-Windows-2.3.0.exe"><strong>Download Caelvyr for Windows · 2.3.0 EXE</strong></a>
    &nbsp; · &nbsp;
    <a href="https://github.com/Ethan-cat-a/NOVA/releases"><strong>All releases</strong></a>
  </p>
  <p>
    <img alt="macOS source" src="https://img.shields.io/badge/source-5.2.0-7C3AED?style=flat-square&logo=apple&logoColor=white" />
    <img alt="Windows source" src="https://img.shields.io/badge/Windows%20source-2.3.0-2857C5?style=flat-square&logo=windows&logoColor=white" />
    <img alt="Backend" src="https://img.shields.io/badge/AI-Caelvyr%20AI-526B91?style=flat-square" />
  </p>
</div>

<div align="center">
  <h2>From a highlighted passage to a practice question</h2>
  <p>On Mac, highlight text and press <kbd>⌃</kbd> + <kbd>⇧</kbd> + <kbd>Space</kbd>. Choose <strong>Explain</strong> in Quick Actions, then ask Caelvyr to quiz you on the passage.</p>
  <a href="docs/images/caelvyr-quick-actions.png">
    <img src="docs/images/caelvyr-quick-actions.png" width="412" alt="Caelvyr suggests Reply for an email, Debug for an error and Explain for a passage. A sample rewrite shows Replace, Save to chat and Copy." />
  </a>
  <p><sub>Three examples of the same toolbar and a draft you can review before replacing the original.</sub></p>
</div>

---

## Choose your platform

**[Caelvyr on the web](https://caelvyr.cometbound.com/)** runs in your browser. Paste a draft to rewrite it, open Study to practice a topic, or create a Word document, PowerPoint presentation or PDF. [Try these example prompts](https://caelvyr.cometbound.com/guide).

<table>
  <tr>
    <td width="50%" valign="top">
      <h3> &nbsp; Caelvyr for macOS</h3>
      <p>Drop files onto the violet handle to open <a href="Caelvyr/USER_GUIDE.md#orbit">Orbit</a>. Option-click the menu bar icon to review background tasks.</p>
      <p><strong>Source 5.2.0 · Native Swift / AppKit</strong></p>
      <p>Built for Mac with an avatar-eyed menu-bar control, a Codex-style workspace for chats and tools, and a persistent draggable side drawer. Switch to a resizable, full-screen window with one button.</p>
      <ul>
        <li>Chat as a guest with optional Google or email/password sign-in</li>
        <li>Model-weighted usage percentages across 5-hour and 7-day windows, with refill balances used automatically when a limit is reached</li>
        <li>Glowing purple owner bar with animated lightning; owner profiles remain unlimited</li>
        <li>macOS 13 or later</li>
        <li>Apple silicon and Intel</li>
        <li>Press <code>⌘⇧Space</code> for the drawer, <code>⌃⇧S</code> for Ask Screen or <code>⌃⇧M</code> for Voice Commands</li>
        <li>Local conversation history</li>
        <li>Search saved chats, rename conversations and delete old ones</li>
        <li>Codex-style full-window workspace with searchable recent chats, conversation previews and a collapsible sidebar</li>
        <li>Quick access to reviewed project patches, local documents, read-only Git status, Word, Xcode and Chrome actions</li>
        <li>Readable formatted answers with hover-to-copy code blocks</li>
        <li>Daily and manual update checks with version details and release notes before approval</li>
        <li>One-click summarize and rewrite actions for copied text</li>
        <li>Press ⌃⇧Space with text selected for Quick Actions and reviewed plain-text edits in supported fields. Services → Ask Caelvyr About Selection works without Accessibility</li>
        <li>Ask about copied text from a prominent header sparkle, the welcome card, app menu, overflow menu, or ⌘K</li>
        <li>Dictate an editable follow-up in the selected-text answer bubble; review it before sending. Speech recognition stays on-device when supported; otherwise Apple may process audio online.</li>
        <li>Turn reviewed selections, PDFs, screenshots and documents into editable study guides; export them as DOCX or PDF</li>
        <li>Owner-generated one-use refill codes; friends can redeem them from guest or signed-in profiles</li>
        <li>Refill balances are applied automatically after a five-hour or weekly usage limit is reached</li>
        <li>Ask about one photo or up to four timestamped video frames with Caelvyr Cloud or a compatible vision model</li>
        <li>Review extracted text from up to five context items total: images, PDFs, Word documents, source-code files or screen captures</li>
        <li>Collapsed source details show attached filenames and PDF pages under relevant replies</li>
        <li>Optionally search PDFs, Word, RTF, Markdown, text and source-code files in folders you choose, one message at a time</li>
        <li>Document search runs locally; at most four relevant excerpts are sent only when you enable it</li>
        <li>With a direct provider, Agent can request calculations, attached-document search, public GitHub reads, Google Search in Chrome and current Chrome page reading</li>
        <li>Choose Safe, Medium or Unrestricted in <a href="Caelvyr/USER_GUIDE.md#use-the-computer-pointer">Computer access</a> to connect a visible pointer to one app. Unrestricted can switch between supported running apps and stays active across replies in the same chat. Use Stop or Reset to return to Safe.</li>
        <li>Inspect a folder, open an app or search in <a href="https://github.com/Ethan-cat-a/Nova-OS/releases/tag/v2.2.1">Vaeltrio 2.2.1</a> with one-time approval in the chat</li>
        <li>Inspect the exact approved arguments and untrusted tool-result block in a temporary activity log under each Agent reply</li>
        <li>Reviewable project patches: select source files, inspect each unified diff, approve files individually and save backups before changes</li>
        <li>Read-only public GitHub repository, file, issue and pull request lookups; no private-repository or write access</li>
        <li>CS Agent replies stream as they arrive with batched rendering and periodic chat-history saves</li>
        <li>Streaming auto-scroll is coalesced to keep long replies smoother while the text continues to appear promptly</li>
        <li>The drawer handle remembers its vertical position independently on each display</li>
        <li>Include read-only Git status for a selected repository on a single request</li>
        <li>Open a Google Search in Chrome or share the current page after reviewing its extracted text; open projects in Xcode or Microsoft Word</li>
        <li>Project changes require explicit per-file approval in the patch review; no arbitrary commands, builds, tests, commits or pushes</li>
        <li>Answer actions appear on hover, with Copy, Try again and DOCX/PDF export for document drafts</li>
        <li>Matches the Mac’s light or dark appearance</li>
      </ul>
      <p><a href="https://github.com/Ethan-cat-a/NOVA/releases/download/v5.2.0/Caelvyr-5.2.0.dmg"><strong>↓ Download Caelvyr for Mac · 5.2.0 DMG</strong></a></p>
      <p><sub>Users on 1.2.0, 1.3.0, or 1.3.1 must install 1.3.2 manually once; users on 1.3.2 can update through the in-app updater.</sub></p>
      <p><a href="Caelvyr/RELEASE_NOTES_v5.2.0.md">Caelvyr 5.2.0 release notes</a> · <a href="Caelvyr/USER_GUIDE.md">Mac user guide</a> · <a href="Caelvyr/README.md">Mac installation guide</a> · <a href="Caelvyr.xcodeproj">Xcode project</a></p>
    </td>
    <td width="50%" valign="top">
      <h3>⊞ &nbsp; Caelvyr for Windows</h3>
      <p><strong>Version 2.3.0 · Python / Tkinter</strong></p>
      <p>A standalone Windows edition for Windows 10 and 11 PCs.</p>
      <ul>
        <li>Chat as a guest with optional Google or email/password sign-in</li>
        <li>Model-weighted usage percentages across rolling 5-hour and 7-day windows</li>
        <li>Choose Caelvyr Cloud, OpenRouter, an OpenAI-compatible endpoint or local Ollama under More → AI Provider</li>
        <li>Discover installed Ollama models in provider settings, then refresh the list after installing another model</li>
        <li>Store hosted-provider keys encrypted with Windows DPAPI; direct provider requests bypass Caelvyr Cloud usage limits</li>
        <li>Stream OpenAI-compatible replies and test provider connections; choose separate models for Rapid, Precision and Agent</li>
        <li>In Coding mode, approve local calculations, attached-document search, and read-only public GitHub lookups before they run</li>
        <li>Glowing purple owner bar with animated lightning; owner profiles remain unlimited</li>
        <li>Windows 10 or Windows 11</li>
        <li>Shortcut: <code>Ctrl + Shift + Space</code></li>
        <li>System tray and floating panel</li>
        <li>Word Doc mode, editable document drafts and reviewed PDF text</li>
        <li>File Explorer “Send to Caelvyr” handoff and reviewed, read-only project-folder context</li>
        <li>Terminal error explainer and four polished Word export styles</li>
        <li>Ctrl+K command palette, per-app mode defaults and adjustable text size</li>
        <li>Panel placement saved per monitor and work area</li>
        <li>Reviewed code patch proposals with per-file approval and local backups</li>
        <li>Session recovery that preserves profiles through temporary connection errors</li>
        <li>Copy, Try again and a manual update check</li>
      </ul>
      <p><a href="https://github.com/Ethan-cat-a/NOVA/releases/download/windows-v2.3.0/Caelvyr-Windows-2.3.0.exe"><strong>↓ Download Caelvyr for Windows · 2.3.0 EXE</strong></a></p>
      <p><a href="NOVA%20Copilot%20Windows/RELEASE_NOTES_v2.3.0.md">Caelvyr 2.3.0 release notes</a> · <a href="NOVA%20Copilot%20Windows/README.md">Windows installation guide</a> · <a href="NOVA%20Copilot%20Windows/">Source</a></p>
    </td>
  </tr>
</table>

> Download Caelvyr 5.2.0 for macOS or 2.3.0 for Windows.

> To install on Mac, open the 5.2.0 DMG and drag **Caelvyr.app** into **Applications**. This free build is ad-hoc signed. Apple hasn’t notarized it, so you may need to approve it under **System Settings → Privacy & Security** the first time.

### Platform release status

[Caelvyr 5.2.0 for Mac](Caelvyr/RELEASE_NOTES_v5.2.0.md) adds [personalization](Caelvyr/USER_GUIDE.md#personalization) for Plus and Pro. In Orbit, Pro users can compare public sources, run a custom Agent or process documents separately with four jobs at a time.

[Caelvyr 5.1.6 for Mac](Caelvyr/RELEASE_NOTES_v5.1.6.md) puts **Plans & billing** in the chat header. Compare Free, Plus and Pro before signing in, resume a pending Alipay checkout or check recent orders in **History**. In the drawer, click **Plans**.

[Caelvyr 5.1.5 for Mac](Caelvyr/RELEASE_NOTES_v5.1.5.md) adds Alipay checkout in **Account → Plans**. Plus costs ¥1 and Pro costs ¥10 for one calendar month. Neither plan renews automatically. Free and Owner access continue as before.

[Caelvyr 5.1.3 for Mac](Caelvyr/RELEASE_NOTES_v5.1.3.md) adds on-device object labels, scene-aware video sampling, opt-in screen crops for Cloud Vision and project-specific memory. Press **⌃⇧S** to ask about a chart or error.

[Caelvyr 5.1.2 for Mac](Caelvyr/RELEASE_NOTES_v5.1.2.md) adds direct cloud reading for English text and dominant colors. Ask for the captions in each frame to get a timestamped list. Other questions use free vision models. [How photo and video analysis works](Caelvyr/USER_GUIDE.md#photos-and-videos).

[Caelvyr 5.1.1 for Mac](Caelvyr/RELEASE_NOTES_v5.1.1.md) reads text and average colors on your Mac. Look for **On this Mac · No upload**. If a provider times out before answering, Caelvyr can show local observations. [See the media guide](Caelvyr/USER_GUIDE.md#photos-and-videos).

[Caelvyr 5.1.0 for Mac](Caelvyr/RELEASE_NOTES_v5.1.0.md) adds photo questions, timestamped video samples and faster seating and budget checklists. [How to use visual analysis](Caelvyr/USER_GUIDE.md#photos-and-videos).

[Caelvyr 5.0.7 for Mac](Caelvyr/RELEASE_NOTES_v5.0.7.md) improves checklist handling, numbered replies and homepage matching. The matching gateway update supports natural-language GitHub file requests and recovers from silent planning connections.

[Caelvyr 5.0.6 for Mac](Caelvyr/RELEASE_NOTES_v5.0.6.md) can display checklist items as soon as you ask, preserve repeated text locally and distinguish inferred homepages from search results. The matching gateway update improves GitHub file reads.

[Caelvyr 5.0.5 for Mac](Caelvyr/RELEASE_NOTES_v5.0.5.md) adds local checks for direct homepage searches. The matching gateway update improves short plans, one-line Python repairs, calculator replies and recovery from stalled connections.

[Caelvyr 5.0.4 for Mac](Caelvyr/RELEASE_NOTES_v5.0.4.md) reduces tool setup for simple text tasks, prioritizes project homepages in search and handles more checklist formats. The matching gateway update checks Python repairs and preserves spacing in quoted GitHub headings.

[Caelvyr 5.0.3 for Mac](Caelvyr/RELEASE_NOTES_v5.0.3.md) checks short Python repairs, restores missing dollar signs and handles more checklist formats. Agent can skip tool setup for simple replies and recover from more temporary cloud and GitHub errors.

[Caelvyr 5.0.2 for Mac](Caelvyr/RELEASE_NOTES_v5.0.2.md) gets common Agent actions to the approval prompt sooner and stops them locally when you decline. Short replies start streaming sooner, and simple checklists and budgets take one planning request.

[Caelvyr 5.0.1 for Mac](Caelvyr/RELEASE_NOTES_v5.0.1.md) speeds up short Rapid replies, restores Precision replies and fixes Git summaries. Agent can search Orbit attachments and retry a temporary provider error without repeating completed tool calls.

[Caelvyr 5.0.0 for Mac](Caelvyr/RELEASE_NOTES_v5.0.0.md) introduces [Orbit](Caelvyr/USER_GUIDE.md#orbit). Compare files, run two tasks at once and keep projects in separate workspaces. Schedule local document highlights and review proposed file moves before anything changes.

[Caelvyr 4.9.0 for Mac](Caelvyr/RELEASE_NOTES_v4.9.0.md) adds [Quick Capture](Caelvyr/USER_GUIDE.md#quick-capture). Turn selected or copied text into a reminder or calendar event. Review the time and destination before adding it.

[Caelvyr 4.8.0 for Mac](Caelvyr/RELEASE_NOTES_v4.8.0.md) adds [Smart Clipboard](Caelvyr/USER_GUIDE.md#smart-clipboard). Search for it in **⌘K** to combine text, preview a cleanup or pin snippets locally. History and **⌘⇧V** are optional.

[Caelvyr 4.7.0 for Mac](Caelvyr/RELEASE_NOTES_v4.7.0.md) adds [Routines](Caelvyr/USER_GUIDE.md#routines). Press **⌘K** and find **Meeting prep** to open Calendar, Notes and FaceTime together. Edit the steps to fit your own workspace.

[Caelvyr 4.6.0 for Mac](Caelvyr/RELEASE_NOTES_v4.6.0.md) adds [Voice Commands](Caelvyr/USER_GUIDE.md#voice-commands). Press **⌃⇧M** to speak or type an action. Review the transcript before opening an app, asking a question or starting a message.

[Caelvyr 4.5.0 for Mac](Caelvyr/RELEASE_NOTES_v4.5.0.md) adds [Ask Screen](Caelvyr/USER_GUIDE.md#ask-screen). Press **⌃⇧S**, select a region and check the text before asking a question in the bubble.

[Caelvyr 4.4.0 for Mac](Caelvyr/RELEASE_NOTES_v4.4.0.md) adds [Quick Reply](Caelvyr/USER_GUIDE.md#quick-reply). Highlight a message, choose a tone and edit the draft in the bubble. Copy it or confirm an insertion point in another app.

[Caelvyr 4.3.0 for Mac](Caelvyr/RELEASE_NOTES_v4.3.0.md) brings rewrites to editable selections and puts everyday actions in **⌘K**. Open an app, format copied text, review a file or insert a saved prompt. [See Quick tools](Caelvyr/USER_GUIDE.md#quick-tools).

Windows 2.3.0 adds approval-gated Agent tools for direct providers.

 > **Mac updater repair:** If you use 1.6.7 or 1.6.8, install the 1.8.0 DMG manually once; those versions cannot install their own updater fix. After that, approve Sparkle updates in-app as usual.

> **Windows install:** Download and open the Windows 2.3.0 EXE above; no ZIP extraction or Python install is needed. The app is unsigned, so Windows SmartScreen may show a warning. GitHub Actions builds it on a Windows runner.

## The essentials

<table>
  <tr>
    <td width="33%" valign="top">
      <h3>⚡ Quick access</h3>
      <p>Bring up a floating assistant with a system-wide shortcut instead of switching tabs.</p>
    </td>
    <td width="33%" valign="top">
      <h3>✦ Three work modes</h3>
      <p>Choose Caelvyr Rapid, Caelvyr Precision or Caelvyr Agent for coding, Word documents and approved local tools.</p>
    </td>
    <td width="33%" valign="top">
      <h3>↗ Live responses</h3>
      <p>See Caelvyr's reply stream into the conversation as it is generated.</p>
    </td>
  </tr>
  <tr>
    <td width="33%" valign="top">
      <h3>▤ Chat history</h3>
      <p>Return to recent conversations saved locally on your device.</p>
    </td>
    <td width="33%" valign="top">
      <h3>⌘ Clipboard controls</h3>
      <p>Use copied text on request. On Mac, you can also turn on local history.</p>
    </td>
    <td width="33%" valign="top">
      <h3>◈ One AI backend</h3>
      <p>Both desktop editions connect to the existing Caelvyr chat service.</p>
    </td>
  </tr>
</table>

## Separate apps. One Caelvyr identity.

The Mac and Windows editions share the Caelvyr identity and existing chat service, but they are independent desktop applications with separate interfaces and build processes.

| | macOS edition | Windows edition |
|---|---|---|
| Application technology | Swift / AppKit | Python / Tkinter |
| Build environment | Xcode on Mac | Python and PyInstaller on Windows |
| Local chat storage | Mac device | Windows device |
| Install guide | [Read guide](Caelvyr/README.md) | [Read guide](NOVA%20Copilot%20Windows/README.md) |

## Privacy and connection

- No AI API key is embedded in either desktop client.
- Chat requests go directly to `https://nova-v8.vercel.app/api/chat`; they do not depend on a Supabase guest session. Sign-in is optional and separate from chat.
- Conversation history is stored locally by each edition.
- Clipboard actions read text on request. Mac 4.8.0 also offers opt-in history in memory for up to 24 hours. Pinned snippets stay in Keychain until removed.
- The Mac edition can review extracted text from images, PDFs, Word, code files and a shared Chrome page before sending it. In project-patch mode, only checked source files are sent; each diff is validated and individually approved before changes, with local backups. Windows can review `.docx`, PDFs, selected Explorer files and a bounded set of files from a folder you choose; code patches are previewed, approved by file, and backed up before applying. Scanned-document OCR and image import are currently Mac-only.
- Screen/window capture uses the macOS 14 or later picker; importing images and PDFs works on macOS 13 or later.
- CS Agent can save generated text as a new `.docx`; formatting, tables and images from an imported file are not preserved.
- Local integrations are scoped: Git is read-only, Chrome page text needs a deliberate share and review, and app handoffs open Xcode or Word without typing into them.

## Google sign-in setup

The desktop clients can sign in with Google through Supabase Auth, avoiding confirmation emails for Google accounts. Project owners must configure a Google OAuth client and the app callback URLs once; see [Google sign-in setup](GOOGLE_SIGN_IN_SETUP.md). Keep the Google client secret in Supabase and out of the app and source repository.

## Project layout

```text
NOVA/
├── Caelvyr/                        # macOS app assets, entitlements and Swift sources
├── Caelvyr.xcodeproj/             # macOS Xcode project
├── NOVA Copilot Windows/          # Separate Windows app and build scripts
└── README.md                      # Platform selector and project overview
```

## Releases

- [Caelvyr for Windows — 2.2.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v2.2.0)
- [Caelvyr for Windows — 2.0.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v2.0.0)
- [Caelvyr for macOS — 2.14.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.14.0)
- [Caelvyr for macOS — 2.12.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.12.0)
- [Caelvyr for macOS — 2.7.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.7.0)
- [Caelvyr for macOS — 2.6.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.6.0)
- [Caelvyr for macOS — 2.5.1](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.5.1)
- [Caelvyr for macOS — 2.5.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.5.0)
- [Caelvyr for Windows — 1.9.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v1.9.0)
- [Caelvyr for macOS — 2.4.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.4.0)
- [Caelvyr for macOS — 2.3.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.3.0)
- [Caelvyr for macOS — 2.2.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.2.0)
- [Caelvyr for macOS — 2.0.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.0.0)
- [Caelvyr for macOS — 1.9.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.9.0)
- [Caelvyr for macOS — 1.8.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.8.0)
- [Caelvyr for macOS — 1.7.2](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.7.2)
- [Caelvyr for macOS — 1.7.1](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.7.1)
- [Caelvyr for macOS — 1.7.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.7.0)
- [Caelvyr for macOS — 1.6.9](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.6.9)
- [Caelvyr for macOS — 1.6.7](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.6.7)
- [Caelvyr for macOS — 1.6.6](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.6.6)
- [Caelvyr for macOS — 1.6.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.6.0)
- [Caelvyr for macOS — 1.5.6](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.5.6)
- [Caelvyr for macOS — 1.5.2](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.5.2)
- [Caelvyr for Windows — 1.5.2](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v1.5.2)
- [Caelvyr for macOS — 1.5.1](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.5.1)
- [Caelvyr for macOS — 1.5.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.5.0)
- [Caelvyr for Windows — 1.5.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v1.5.0)
- [Caelvyr for macOS — 1.4.7](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.4.7)
- [Caelvyr for macOS — 1.4.2](CHANGELOG.md#caelvyr-version-142-2026-11-05)
- [Caelvyr for Windows — 1.4.2](CHANGELOG.md#caelvyr-for-windows-version-142-2026-11-05)
- [Caelvyr for macOS — 1.4.1](CHANGELOG.md#caelvyr-version-141-2026-11-05)
- [Caelvyr for macOS — 1.4.0](CHANGELOG.md#caelvyr-version-140-2026-11-05)
- [Caelvyr for macOS — 1.3.5](CHANGELOG.md#caelvyr-version-135-2026-11-05)
- [Caelvyr for macOS — 1.3.3](CHANGELOG.md#caelvyr-version-133)
- [Caelvyr for macOS — 1.3.2](CHANGELOG.md#caelvyr-version-132)
- [Caelvyr for macOS — 1.3.1](CHANGELOG.md#caelvyr-version-131)
- [Caelvyr for macOS — 1.3.0](CHANGELOG.md#caelvyr-version-130)
- [Caelvyr for macOS — 1.2.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.2.0)
- [Caelvyr for Windows — 1.4.2](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v1.4.2)
- [Caelvyr for Windows — 1.1.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v1.1.0)
- [Caelvyr for Windows — 1.4.2 release notes](NOVA%20Copilot%20Windows/RELEASE_NOTES_v1.4.2.md)
- [Caelvyr for Windows — 1.1.0 release notes](NOVA%20Copilot%20Windows/RELEASE_NOTES_v1.1.0.md)
- [Caelvyr for Windows — 1.0.0 release notes](NOVA%20Copilot%20Windows/RELEASE_NOTES_v1.0.0.md)

---

<div align="center">
  <img src="Caelvyr/Assets.xcassets/AppIcon.appiconset/icon_512x512.png" width="36" height="36" alt="Caelvyr app icon" />
  <p><strong>CAELVYR</strong></p>
  <sub>Made to keep Caelvyr within reach.</sub>
</div>
