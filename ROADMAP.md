# Caelvyr Product Ideas

Updated December 31, 2026. Ideas below may change as people try the app.

## Everyday desktop assistant

[Caelvyr 5.2.0 for Mac](Caelvyr/RELEASE_NOTES_v5.2.0.md) adds [personalization](Caelvyr/USER_GUIDE.md#personalization) for Plus and Pro. In Orbit, Pro users can compare public sources, run a custom Agent or process documents separately with four jobs at a time.

[Caelvyr 5.1.6 for Mac](Caelvyr/RELEASE_NOTES_v5.1.6.md) puts **Plans & billing** in the chat header. Compare Free, Plus and Pro before signing in, resume a pending Alipay checkout or check recent orders in **History**. In the drawer, click **Plans**.

[Caelvyr 5.1.5 for Mac](Caelvyr/RELEASE_NOTES_v5.1.5.md) adds Alipay checkout in **Account → Plans**. Plus costs ¥1 and Pro costs ¥10 for one calendar month. Neither plan renews automatically. Free and Owner access continue as before.

[Caelvyr 5.1.3 for Mac](Caelvyr/RELEASE_NOTES_v5.1.3.md) adds on-device object labels, scene-aware video sampling, opt-in screen crops for Cloud Vision and project-specific memory. Press **⌃⇧S** to ask about a chart or error.

[Caelvyr 5.1.2 for Mac](Caelvyr/RELEASE_NOTES_v5.1.2.md) adds direct cloud text and color extraction, plus an ordered video frame sheet for free models that accept one image.

[Caelvyr 5.1.1 for Mac](Caelvyr/RELEASE_NOTES_v5.1.1.md) reads text and average colors on your Mac, offers local observations after a timeout and shortens the wait for a backup vision provider. [Learn how to inspect media on your Mac](Caelvyr/USER_GUIDE.md#photos-and-videos).

[Caelvyr 5.1.0 for Mac](Caelvyr/RELEASE_NOTES_v5.1.0.md) adds photo questions, timestamped video frames, local text and subject recognition, and faster budget checklists. [Learn how to inspect media on your Mac](Caelvyr/USER_GUIDE.md#photos-and-videos).

[Caelvyr 5.0.7 for Mac](Caelvyr/RELEASE_NOTES_v5.0.7.md) keeps compound checklist items together, handles changing values on numbered lines and lets you ask for public GitHub files in ordinary language.

[Caelvyr 5.0.6 for Mac](Caelvyr/RELEASE_NOTES_v5.0.6.md) shows listed checklist items immediately, preserves repeated text locally and improves homepage search and GitHub file recovery.

[Caelvyr 5.0.5 for Mac](Caelvyr/RELEASE_NOTES_v5.0.5.md) checks homepage links locally. Cloud Agent improves short plans, checks more one-line Python repairs and can recover from a stalled connection without repeating completed tools.

[Caelvyr 5.0.4 for Mac](Caelvyr/RELEASE_NOTES_v5.0.4.md) skips tool setup on short text tasks, prioritizes project homepages and displays more checklist formats. Cloud Agent checks Python repairs and preserves spacing in GitHub headings.

[Caelvyr 5.0.3 for Mac](Caelvyr/RELEASE_NOTES_v5.0.3.md) checks short Python repairs, restores missing dollar signs and handles more checklist formats. Agent can skip tool setup for simple replies and recover from more temporary cloud and GitHub errors.

[Caelvyr 5.0.2 for Mac](Caelvyr/RELEASE_NOTES_v5.0.2.md) gets common Agent actions to the approval prompt sooner and stops them locally when you decline. Short replies start streaming sooner, and simple checklists and budgets take one planning request.

[Caelvyr 5.0.1 for Mac](Caelvyr/RELEASE_NOTES_v5.0.1.md) speeds up short Rapid replies, restores Precision replies and fixes Git summaries. Agent can search Orbit attachments and retry a temporary provider error without repeating completed tool calls.

[Caelvyr 5.0.0 for Mac](Caelvyr/RELEASE_NOTES_v5.0.0.md) introduces [Orbit](Caelvyr/USER_GUIDE.md#orbit) with mixed sources, background tasks, workspaces, local schedules and reviewed folder moves.

[Caelvyr 4.9.0 for Mac](Caelvyr/RELEASE_NOTES_v4.9.0.md) adds [Quick Capture](Caelvyr/USER_GUIDE.md#quick-capture) for reviewed reminders and events from selections, Smart Clipboard, typed text and Voice Commands.

[Caelvyr 4.8.0 for Mac](Caelvyr/RELEASE_NOTES_v4.8.0.md) adds [Smart Clipboard](Caelvyr/USER_GUIDE.md#smart-clipboard) with optional history, pinned snippets, local text actions and reviewed insertion.

[Caelvyr 4.7.0 for Mac](Caelvyr/RELEASE_NOTES_v4.7.0.md) adds editable Routines with action previews, remembered launch approvals, reviewed file sorting and an on-device agenda.

[Caelvyr 4.6.0 for Mac](Caelvyr/RELEASE_NOTES_v4.6.0.md) adds Voice Commands for opening apps and websites, asking questions, working with selected text and starting message drafts.

[Caelvyr 4.5.0 for Mac](Caelvyr/RELEASE_NOTES_v4.5.0.md) adds Ask Screen with local text recognition, reviewed questions and optional image sharing for direct vision models.

[Caelvyr 4.4.0 for Mac](Caelvyr/RELEASE_NOTES_v4.4.0.md) adds Quick Reply, a composer for rough notes, optional personal writing examples and reviewed insertion. The welcome screen offers an offline demo.

[Caelvyr 4.3.0 for Mac](Caelvyr/RELEASE_NOTES_v4.3.0.md) puts common tasks within easy reach while keeping the drawer simple. Select text to rewrite it, use **⌘K** to open apps and documents, format the clipboard locally, review a file action or reuse a saved prompt. Only explicit actions send content to a provider. Study remains available through search and the **…** menu.

## Earlier releases and study features

The selected-text Service shipped in 2.6.0, reviewed study-note preparation in 2.7.0, editable DOCX/PDF export in 2.8.0, and the command palette in 2.9.0. Version 2.11.0 added the streaming answer bubble and copied-text entry points; 2.16.0 brings Ask Caelvyr forward in the header and onboarding; 2.17.0 adds voice follow-ups with an editable transcript and explicit send step.

Version 3.0.0 adds inline approvals, reviewed Terminal output, app handoffs and Vaeltrio 2.2.1 integration. See the [Agent guide](Caelvyr/USER_GUIDE.md#let-agent-use-tools).

### 1. Ask Caelvyr about selected text — shipped in 2.6.0

- The **Ask Caelvyr** macOS Service sends selected text into a reviewed prompt composer.
- Selection is read only when invoked. Clipboard history is a separate opt-in feature in 4.8.0.
- Service availability depends on whether the source app exposes selected text. Optional Accessibility support or region capture can be explored later if users need broader compatibility.
- The 2.11.0 answer bubble streams beside the pointer without switching to the main panel. A copied-text action offers the same bubble when a source app does not expose Services.

### 2. Page or PDF to study notes — shipped in 2.7.0

- Share a page or attach a PDF or document, preview the extracted content, and explicitly send it with a study prompt.
- Generate structured notes, definitions, formulas, examples and self-test questions from user-provided material.
- Keep source names and available PDF page details visible, and retain the review steps before sending or saving.

### 3. Study context and memory

In Caelvyr 3.5.0 for Mac, users can write and edit local notes, select what goes to the chosen provider, and skip one message. The bubble has Explain simpler, Quiz me and Save to chat.

The Mac 4.0.0 preview adds [Study](Caelvyr/USER_GUIDE.md#study) with local subject profiles, optional notes, guided tutoring, adaptive practice exams and subject flashcard decks. Quick Actions can explain formulas and prepare a passage for practice. On macOS 14 or later, learners can also crop a diagram before sharing it.

The [Mac 4.1.0](Caelvyr/RELEASE_NOTES_v4.1.0.md) keeps the same three Study tabs. Learn and Practice can resume a saved session and show sources for selected PDF pages. Review combines local daily practice, a collapsible Mistake Notebook and Smart Retest.

[Caelvyr 4.2.0 for Mac](Caelvyr/RELEASE_NOTES_v4.2.0.md) adds Teach Me Back, optional timed practice, a countdown and study plan, topic mastery, study streaks and an exam readiness estimate based on recent answers.

## Gemini’s five suggestions

### Terminal error fixer

- Windows already lists a Terminal error explainer. A Mac version could start with selected error text and the Ask Caelvyr Service.
- Avoid automatically scraping a terminal, running commands, or changing a shell session. Offer a suggested command or reviewed patch for the user to apply.
- This is useful for coding, but it should follow the study-selection foundation rather than lead the study-focused direction.

### Performance and cold-start diagnostics

- Caelvyr’s Mac client already records `URLSessionTaskMetrics` such as TLS and first-byte timing in local logs. It does not currently show a stats pill.
- An optional Diagnostics panel could show measured connection reuse, first-token latency, and memory usage. Avoid fixed promotional numbers: latency and memory vary by machine, model, and network.
- Keep diagnostics out of the normal chat header so the study UI remains uncluttered.

### Bring Your Own Key and local Ollama — Mac shipped in 2.10.0; Windows shipped in 2.0.0

- Add provider settings for Caelvyr Cloud, OpenRouter, OpenAI-compatible custom endpoints, and local Ollama on macOS and Windows.
- Store keys in macOS Keychain or Windows DPAPI and send direct-provider requests straight to the selected endpoint. Hosted providers may charge the user; local Ollama needs a compatible model and sufficient hardware.
- Keep Caelvyr Cloud as the default and separate its shared quota from direct-provider usage. Cloud-only agent plugins stay unavailable in direct mode; local tools remain explicit app actions.
- Windows 2.0.0 includes the same direct-provider options, DPAPI key storage, connection test and SSE streaming in the standalone EXE.

## Next update candidates from the latest brainstorm

These are backlog suggestions, not release promises. Mac BYOK/Ollama shipped in 2.10.0; Windows 2.0.0 brought direct providers and 2.1.0 adds model discovery. Per-mode model routing shipped in Mac 2.14.0 and Windows 2.2.0.

1. **Ollama model discovery:** shipped for macOS in 2.13.0 and Windows in 2.1.0; both clients query local `api/tags` and offer a refreshable model picker.
2. **Per-mode direct-provider models:** implemented in Mac 2.14.0 and Windows 2.2.0 source; each response mode can route to a different model.
3. **Local Agent tools for BYOK/Ollama:** implemented in the 2.15.0 Mac and 2.3.0 Windows source. Direct-provider Agent can request arithmetic, attached-document search and public GitHub reads. Mac also supports Google Search and reading the current Chrome page. The app shows the tool name and arguments for approval; tools cannot execute commands or write files/repositories.
4. **README demo GIF:** add a short real workflow showing the menu-bar shortcut, Ollama, an approved Agent tool call, and reviewed patch flow. Keep release/install instructions and Gatekeeper details accurate.

### Selection-to-diff anywhere

- Reuse the selected-text entry point for coding: ask about a selected function, then offer a unified diff for review.
- Keep the diff preview and per-file approval. Do not attempt to edit arbitrary external apps or apply changes without review.
- Scope the first version to text and code selections exposed through Services; add Accessibility support only as an opt-in fallback.

### Page/PDF study guide export — implemented in Caelvyr 2.8.0

- Combines selected text, shared browser pages, PDF/OCR extraction and provided documents in the reviewed study-note flow.
- Offers a separate editor and save action for DOCX or PDF, preserving source names and PDF page details when present.
- Keep generated notes editable and retain explicit review/send/save steps. No paid web search is involved.

## December 18 brainstorm: browser and personal workflow

These are proposals shared by the user, inspired by SupaSidebar, Dottie.ai and Vellum. They are candidates, not release commitments.

1. **Vaeltrio ad and tracker blocking:** Use WebKit `WKContentRuleList` for built-in content rules, enabled by default with a clear setting to pause blocking and manage exceptions. Keep filter updates transparent and check page compatibility and resource use before calling it lightweight.
2. **Caelvyr voice to bubble — shipped in 2.17.0:** The selection answer bubble has a one-tap microphone action. Permission is requested after the user taps, on-device recognition is preferred when available, and the editable transcript requires an explicit send.
3. **Opt-in local memory — shipped in Mac 3.5.0.** Notes are stored in local app preferences. Open Memory to view, edit or clear them and choose which to share.
4. **Agent prompt-injection and approval polish — shipped in Caelvyr 2.16.0:** Tool results are fenced with unique untrusted-data boundaries before the next provider request. An expandable, session-only log shows the approved arguments, the exact framed content prepared for the provider, and whether that follow-up request returned successfully.
5. **Vaeltrio as an Agent target:** Add approved, read-only access to the active Vaeltrio page and search, matching the existing browser context features. Review the requested page and data before each approval. For repository cleanup, list old `release/*` branches and remove only branches confirmed merged and no longer needed.
6. **Put Ask Caelvyr first — shipped in Caelvyr 2.16.0:** Make copied-text asking a prominent, first-level action and explain the direct selected-text Service in onboarding. The header and welcome screen now put the action before the other examples.

## Small polish ideas

- **⌘K command palette** for new chats, modes, attachments, study notes, and context options — shipped in Caelvyr 2.9.0.
- Click a usage meter to see rolling reset times without adding more permanent header content.
- Mac 3.5.0 includes **Continue** and **Shorten** on hover. Consider **Make a task list** next.
- Show a concise release summary before update approval.

## Suggested order

1. Try the Mac 3.5.0 memory and quiz features with real study material before expanding to subject profiles.
2. Prototype Vaeltrio content blocking and validate site compatibility and resource use when requested.
3. Add Vaeltrio Agent access with the existing approval model; clean up only verified stale branches.
5. Add a README demo GIF for the approved Agent tool flow.
