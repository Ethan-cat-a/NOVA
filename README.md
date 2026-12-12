<div align="center">
  <img src="https://raw.githubusercontent.com/Ethan-cat-a/NOVA/main/NOVA%20Copilot/Assets.xcassets/AppIcon.appiconset/icon_512x512.png" width="112" height="112" alt="NOVA Copilot original app icon" />
  <h1>NOVA COPILOT</h1>
  <p><strong>Your AI copilot. Wherever you work.</strong></p>
  <p>A focused desktop companion for NOVA V8 — one shortcut away on Mac or Windows.</p>
  <p><strong>macOS 2.1.2 improves model recovery and supports local fine-tuned models.</strong></p>
  <p>
    <a href="https://github.com/Ethan-cat-a/NOVA/releases/download/v2.1.2/NOVA-Copilot-2.1.2.dmg"><strong>Download latest macOS app · 2.1.2 DMG</strong></a>
    &nbsp; · &nbsp;
    <a href="https://github.com/Ethan-cat-a/NOVA/releases/download/windows-v1.7.0/NOVA-Copilot-Windows-1.7.0.exe"><strong>Download Windows app · 1.7.0</strong></a>
    &nbsp; · &nbsp;
    <a href="https://github.com/Ethan-cat-a/NOVA/releases"><strong>All releases</strong></a>
  </p>
  <p>
    <img alt="macOS source" src="https://img.shields.io/badge/source-2.1.2-263C63?style=flat-square&logo=apple&logoColor=white" />
    <img alt="Windows source" src="https://img.shields.io/badge/Windows%20source-1.7.0-2857C5?style=flat-square&logo=windows&logoColor=white" />
    <img alt="Backend" src="https://img.shields.io/badge/AI-NOVA%20V8-526B91?style=flat-square" />
  </p>
</div>

---

## Choose your platform

<table>
  <tr>
    <td width="50%" valign="top">
      <h3> &nbsp; NOVA Copilot for macOS</h3>
      <p><strong>Source version 2.1.2 · Native Swift / AppKit</strong></p>
      <p>Built for Mac with an avatar-eyed menu-bar control, floating assistant panel and persistent draggable edge launcher.</p>
      <ul>
        <li>Chat as a guest with optional Google or email/password sign-in</li>
        <li>25 messages per UTC day; one-time owner code for the private unlimited profile</li>
        <li>macOS 13 or later</li>
        <li>Apple silicon and Intel</li>
        <li>Shortcut: <code>⌘ + ⇧ + Space</code></li>
        <li>Local conversation history</li>
        <li>Search saved chats, rename conversations and delete old ones</li>
        <li>Readable formatted answers with hover-to-copy code blocks</li>
        <li>Daily checks and background installation of verified signed updates, plus manual version and release-note details</li>
        <li>One-click summarize and rewrite actions for copied text</li>
        <li>Review extracted text from up to five context items total: images, PDFs, Word documents, source-code files or screen captures</li>
        <li>Collapsed source details show attached filenames and PDF pages under relevant replies</li>
        <li>Optionally search PDFs, Word, RTF, Markdown, text and source-code files in folders you choose, one message at a time</li>
        <li>Document search runs locally; at most four relevant excerpts are sent only when you enable it</li>
        <li>CS Agent combines coding help, Word drafts and the existing allowlisted Agent plugins</li>
        <li>Reviewable project patches: select source files, inspect each unified diff, approve files individually and save backups before changes</li>
        <li>Read-only public GitHub repository, file, issue and pull request lookups; no private-repository or write access</li>
        <li>CS Agent replies stream as they arrive with batched rendering and periodic chat-history saves</li>
        <li>Detects blank model streams and retries the backup NOVA V8 gateway before reporting an error</li>
        <li>Owner mode discovers the model served by the local GPU; the launcher accepts a fine-tuned model path and alias</li>
        <li>Streaming auto-scroll is coalesced to keep long replies smoother while the text continues to appear promptly</li>
        <li>The drawer handle remembers its vertical position independently on each display</li>
        <li>Include read-only Git status for a selected repository on a single request</li>
        <li>Open a Google Search in Chrome or share the current page after reviewing its extracted text; open projects in Xcode or Microsoft Word</li>
        <li>Project changes require explicit per-file approval in the patch review; no arbitrary commands, builds, tests, commits or pushes</li>
        <li>Answer actions appear on hover, with Copy, Try again and Word export</li>
        <li>Resizable composer grows with your prompt, with a drag handle for extra writing space</li>
        <li>Unsent drafts are saved per chat and restored locally on this Mac</li>
        <li>Compact chips show selected attachments, My Documents and Git status for the next message</li>
        <li>Matches the Mac’s light or dark appearance</li>
      </ul>
      <p><a href="https://github.com/Ethan-cat-a/NOVA/releases/download/v2.1.2/NOVA-Copilot-2.1.2.dmg"><strong>↓ Latest published Mac release · 2.1.2 DMG</strong></a></p>
      <p><sub>Users on 1.2.0, 1.3.0, or 1.3.1 must install 1.3.2 manually once; users on 1.3.2 can update through the in-app updater.</sub></p>
      <p><a href="NOVA%20Copilot/README.md">Mac installation guide</a> · <a href="NOVA%20Copilot.xcodeproj">Xcode project</a></p>
    </td>
    <td width="50%" valign="top">
      <h3>⊞ &nbsp; NOVA Copilot for Windows</h3>
      <p><strong>Source version 1.7.0 · Python / Tkinter</strong></p>
      <p>A standalone Windows edition for Windows 10 and 11 PCs.</p>
      <ul>
        <li>Chat as a guest with optional Google or email/password sign-in</li>
        <li>25 messages per UTC day; one-time owner code for the private unlimited profile</li>
        <li>Windows 10 or Windows 11</li>
        <li>Shortcut: <code>Ctrl + Shift + Space</code></li>
        <li>System tray and floating panel</li>
        <li>Word Doc mode, editable document drafts and reviewed PDF text</li>
        <li>File Explorer “Send to NOVA” handoff and reviewed, read-only project-folder context</li>
        <li>Terminal error explainer and four polished Word export styles</li>
        <li>Ctrl+K command palette, per-app mode defaults and adjustable text size</li>
        <li>Panel placement saved per monitor and work area</li>
        <li>Reviewed code patch proposals with per-file approval and local backups</li>
        <li>Session recovery that preserves profiles through temporary connection errors</li>
        <li>Copy, Try again and a manual update check</li>
      </ul>
      <p><a href="https://github.com/Ethan-cat-a/NOVA/releases/download/windows-v1.7.0/NOVA-Copilot-Windows-1.7.0.exe"><strong>↓ Download Windows app · 1.7.0 EXE</strong></a></p>
      <p><a href="NOVA%20Copilot%20Windows/README.md">Windows installation guide</a> · <a href="NOVA%20Copilot%20Windows/RELEASE_NOTES_v1.7.0.md">Source 1.7.0 notes</a> · <a href="NOVA%20Copilot%20Windows/">Source</a></p>
    </td>
  </tr>
</table>

> Version 2.1.2 is the current published macOS release. Windows 1.7.0 is available as a standalone EXE below.

> **Mac install:** Open the downloaded DMG and drag **NOVA Copilot.app** onto the **Applications** shortcut. This build is ad-hoc signed but not signed with an Apple Developer ID or notarized; macOS may ask you to approve it under **System Settings → Privacy & Security** the first time.

 > **Mac updater repair:** If you use 1.6.7 or 1.6.8, install the 1.8.0 DMG manually once; those versions cannot install their own updater fix. After that, approve Sparkle updates in-app as usual.

> **Windows install:** Download and open the Windows 1.7.0 EXE above; no ZIP extraction or Python install is needed. The app is unsigned, so Windows SmartScreen may show a warning. GitHub Actions builds it on a Windows runner.

## The essentials

<table>
  <tr>
    <td width="33%" valign="top">
      <h3>⚡ Quick access</h3>
      <p>Bring up a floating assistant with a system-wide shortcut instead of switching tabs.</p>
    </td>
    <td width="33%" valign="top">
      <h3>✦ Three work modes</h3>
      <p>Choose Fast, Hard Thinker or CS Agent for coding, Word documents and approved local tools.</p>
    </td>
    <td width="33%" valign="top">
      <h3>↗ Live responses</h3>
      <p>See Nova's reply stream into the conversation as it is generated.</p>
    </td>
  </tr>
  <tr>
    <td width="33%" valign="top">
      <h3>▤ Chat history</h3>
      <p>Return to recent conversations saved locally on your device.</p>
    </td>
    <td width="33%" valign="top">
      <h3>⌘ Clipboard on request</h3>
      <p>Insert copied text when you choose. The apps do not continuously monitor clipboard contents.</p>
    </td>
    <td width="33%" valign="top">
      <h3>◈ One AI backend</h3>
      <p>Both desktop editions connect to the existing NOVA V8 chat service.</p>
    </td>
  </tr>
</table>

## Separate apps. One NOVA identity.

The Mac and Windows editions share the same product identity and NOVA V8 service, but they are independent desktop applications with separate interfaces and build processes.

| | macOS edition | Windows edition |
|---|---|---|
| Application technology | Swift / AppKit | Python / Tkinter |
| Build environment | Xcode on Mac | Python and PyInstaller on Windows |
| Local chat storage | Mac device | Windows device |
| Install guide | [Read guide](NOVA%20Copilot/README.md) | [Read guide](NOVA%20Copilot%20Windows/README.md) |

## Privacy and connection

- No NOVA V8 API key is embedded in either desktop client.
- Owner Fast and Hard Thinker requests try the private AutoDL GPU over a loopback SSH tunnel, then fall back to the authenticated `https://nova-v8.vercel.app/api/chat` service. CS Agent and other accounts stay on the gateway.
- Conversation history is stored locally by each edition.
- Clipboard text is only read when you explicitly choose the clipboard action.
- The Mac edition can review extracted text from images, PDFs, Word, code files and a shared Chrome page before sending it. In project-patch mode, only checked source files are sent; each diff is validated and individually approved before changes, with local backups. Windows can review `.docx`, PDFs, selected Explorer files and a bounded set of files from a folder you choose; code patches are previewed, approved by file, and backed up before applying. Scanned-document OCR and image import are currently Mac-only.
- Screen/window capture uses the macOS 14 or later picker; importing images and PDFs works on macOS 13 or later.
- CS Agent can save generated text as a new `.docx`; formatting, tables and images from an imported file are not preserved.
- Local integrations are scoped: Git is read-only, Chrome page text needs a deliberate share and review, and app handoffs open Xcode or Word without typing into them.

## Use the private AutoDL GPU on macOS

The Mac app tries the local Qwen4 endpoint first for the owner account in Fast and Hard Thinker modes. Fast disables Qwen4's reasoning tokens for a direct reply; Thinker modes enable reasoning while the app displays only the final answer. If the tunnel or GPU server is unavailable before the first token, the app falls back to the authenticated Vercel gateway and its existing OpenRouter route. CS Agent stays on the gateway because its tools run there. The Windows app still uses the gateway.

AutoDL's individual-user route uses an SSH tunnel; the GPU API stays private and listens on the instance at `127.0.0.1:6006`. This instance has the Qwen4 35B A3B Q8 GGUF model. Copy the server launcher to the instance, then run it in a detached `screen` session so it survives SSH disconnects:

```sh
scp -P 38598 scripts/start-nova-gpu-server.sh root@connect.cqa1.seetacloud.com:/root/autodl-tmp/
ssh -p 38598 root@connect.cqa1.seetacloud.com 'chmod +x /root/autodl-tmp/start-nova-gpu-server.sh && screen -dmS nova-gpu /root/autodl-tmp/start-nova-gpu-server.sh'
ssh -p 38598 root@connect.cqa1.seetacloud.com 'curl -sS http://127.0.0.1:6006/health'
```

On the Mac, keep this SSH tunnel running while using local inference. The script defaults to this instance's SSH port; override it with `NOVA_AUTODL_SSH_PORT` if AutoDL changes the port:

```sh
./scripts/open-nova-gpu-tunnel.sh
```

The app calls `http://127.0.0.1:6006/v1/chat/completions`. If the local API is stopped or unreachable, chat goes back through Vercel/OpenRouter. The Mac build must be updated for local routing to take effect.

## Google sign-in setup

The desktop clients can sign in with Google through Supabase Auth, avoiding confirmation emails for Google accounts. Project owners must configure a Google OAuth client and the app callback URLs once; see [Google sign-in setup](GOOGLE_SIGN_IN_SETUP.md). Keep the Google client secret in Supabase and out of the app and source repository.

## Project layout

```text
NOVA/
├── NOVA Copilot/                  # macOS app assets, entitlements and Swift sources
├── NOVA Copilot.xcodeproj/        # macOS Xcode project
├── NOVA Copilot Windows/          # Separate Windows app and build scripts
└── README.md                      # Platform selector and project overview
```

## Releases

- [NOVA Copilot for macOS — 2.0.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v2.0.0)
- [NOVA Copilot for macOS — 1.9.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.9.0)
- [NOVA Copilot for macOS — 1.8.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.8.0)
- [NOVA Copilot for macOS — 1.7.2](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.7.2)
- [NOVA Copilot for macOS — 1.7.1](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.7.1)
- [NOVA Copilot for macOS — 1.7.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.7.0)
- [NOVA Copilot for macOS — 1.6.9](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.6.9)
- [NOVA Copilot for macOS — 1.6.7](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.6.7)
- [NOVA Copilot for Windows — 1.7.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v1.7.0)
- [NOVA Copilot for macOS — 1.6.6](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.6.6)
- [NOVA Copilot for macOS — 1.6.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.6.0)
- [NOVA Copilot for macOS — 1.5.6](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.5.6)
- [NOVA Copilot for macOS — 1.5.2](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.5.2)
- [NOVA Copilot for Windows — 1.5.2](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v1.5.2)
- [NOVA Copilot for macOS — 1.5.1](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.5.1)
- [NOVA Copilot for macOS — 1.5.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.5.0)
- [NOVA Copilot for Windows — 1.5.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v1.5.0)
- [NOVA Copilot for macOS — 1.4.7](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.4.7)
- [NOVA Copilot for macOS — 1.4.2](CHANGELOG.md#nova-copilot-version-142-2026-11-05)
- [NOVA Copilot for Windows — 1.4.2](CHANGELOG.md#nova-copilot-for-windows-version-142-2026-11-05)
- [NOVA Copilot for macOS — 1.4.1](CHANGELOG.md#nova-copilot-version-141-2026-11-05)
- [NOVA Copilot for macOS — 1.4.0](CHANGELOG.md#nova-copilot-version-140-2026-11-05)
- [NOVA Copilot for macOS — 1.3.5](CHANGELOG.md#nova-copilot-version-135-2026-11-05)
- [NOVA Copilot for macOS — 1.3.3](CHANGELOG.md#nova-copilot-version-133)
- [NOVA Copilot for macOS — 1.3.2](CHANGELOG.md#nova-copilot-version-132)
- [NOVA Copilot for macOS — 1.3.1](CHANGELOG.md#nova-copilot-version-131)
- [NOVA Copilot for macOS — 1.3.0](CHANGELOG.md#nova-copilot-version-130)
- [NOVA Copilot for macOS — 1.2.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/v1.2.0)
- [NOVA Copilot for Windows — 1.4.2](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v1.4.2)
- [NOVA Copilot for Windows — 1.1.0](https://github.com/Ethan-cat-a/NOVA/releases/tag/windows-v1.1.0)
- [NOVA Copilot for Windows — 1.4.2 release notes](NOVA%20Copilot%20Windows/RELEASE_NOTES_v1.4.2.md)
- [NOVA Copilot for Windows — 1.1.0 release notes](NOVA%20Copilot%20Windows/RELEASE_NOTES_v1.1.0.md)
- [NOVA Copilot for Windows — 1.0.0 release notes](NOVA%20Copilot%20Windows/RELEASE_NOTES_v1.0.0.md)

---

<div align="center">
  <img src="https://raw.githubusercontent.com/Ethan-cat-a/NOVA/main/NOVA%20Copilot/Assets.xcassets/AppIcon.appiconset/icon_512x512.png" width="36" height="36" alt="NOVA Copilot icon" />
  <p><strong>NOVA COPILOT</strong></p>
  <sub>Made to keep NOVA within reach.</sub>
</div>
