# Caelvyr Product Ideas

Collected December 14, 2026. This is a brainstorm backlog, not a committed release plan.

## Direction: Caelvyr Study

Make Caelvyr useful from the material a person is already reading: select text, ask a question, and keep learning without switching apps.

**Current status:** The first slice shipped in Caelvyr 2.6.0. Caelvyr 2.7.0 adds reviewed study-note preparation from selected text, screenshots, PDFs and documents. Caelvyr 2.8.0 adds an editable review editor with `.docx` and `.pdf` export. Caelvyr 2.9.0 adds a compact command palette. GitHub Actions builds the universal DMG and Sparkle ZIP; the Services menu action has not been exercised locally because this Mac does not have the full Xcode app selected.

### 1. Ask Caelvyr about selected text — shipped in 2.6.0

- The **Ask Caelvyr** macOS Service sends selected text into a reviewed prompt composer.
- Selection is read only when invoked; Caelvyr does not monitor the screen or clipboard continuously.
- Service availability depends on whether the source app exposes selected text. Optional Accessibility support or region capture can be explored later if users need broader compatibility.

### 2. Page or PDF to study notes — shipped in 2.7.0

- Share a page or attach a PDF or document, preview the extracted content, and explicitly send it with a study prompt.
- Generate structured notes, definitions, formulas, examples and self-test questions from user-provided material.
- The current working tree adds an editable guide and DOCX/PDF save actions; this follow-up is not in the published 2.7.0 release yet.
- Keep source names and available PDF page details visible, and retain the review steps before sending or saving.

### 3. Study context and memory

- Add optional local subject profiles, such as Biology or Calculus, with preferred explanation level and study goals.
- Keep profiles on the Mac and let the user choose one per chat; do not silently attach saved documents to requests.
- Add a Socratic option that asks the learner a question before revealing the answer.

## Gemini’s five suggestions

### Terminal error fixer

- Windows already lists a Terminal error explainer. A Mac version could start with selected error text and the Ask Caelvyr Service.
- Avoid automatically scraping a terminal, running commands, or changing a shell session. Offer a suggested command or reviewed patch for the user to apply.
- This is useful for coding, but it should follow the study-selection foundation rather than lead the study-focused direction.

### Performance and cold-start diagnostics

- Caelvyr’s Mac client already records `URLSessionTaskMetrics` such as TLS and first-byte timing in local logs. It does not currently show a stats pill.
- An optional Diagnostics panel could show measured connection reuse, first-token latency, and memory usage. Avoid fixed promotional numbers: latency and memory vary by machine, model, and network.
- Keep diagnostics out of the normal chat header so the study UI remains uncluttered.

### Bring Your Own Key and local Ollama — Mac shipped in 2.10.0; Windows source in development

- Add provider settings for Caelvyr Cloud, OpenRouter, OpenAI-compatible custom endpoints, and local Ollama on macOS and Windows.
- Store keys in macOS Keychain or Windows DPAPI and send direct-provider requests straight to the selected endpoint. Hosted providers may charge the user; local Ollama needs a compatible model and sufficient hardware.
- Keep Caelvyr Cloud as the default and separate its shared quota from direct-provider usage. Cloud-only agent plugins stay unavailable in direct mode; local tools remain explicit app actions.

### Selection-to-diff anywhere

- Reuse the selected-text entry point for coding: ask about a selected function, then offer a unified diff for review.
- Keep the diff preview and per-file approval. Do not attempt to edit arbitrary external apps or apply changes without review.
- Scope the first version to text and code selections exposed through Services; add Accessibility support only as an opt-in fallback.

### Page/PDF study guide export — implemented in Caelvyr 2.8.0

- Combines selected text, shared browser pages, PDF/OCR extraction and provided documents in the reviewed study-note flow.
- Offers a separate editor and save action for DOCX or PDF, preserving source names and PDF page details when present.
- Keep generated notes editable and retain explicit review/send/save steps. No paid web search is involved.

## Small polish ideas

- **⌘K command palette** for new chats, modes, attachments, study notes, and context options — shipped in Caelvyr 2.9.0.
- Click a usage meter to see rolling reset times without adding more permanent header content.
- Add small hover actions for **Continue**, **Shorten**, and **Make a task list**.
- Show a concise release summary before update approval.

## Suggested order

1. Ask Caelvyr about selected text with preview and study actions.
2. Add local subject profiles and optional Socratic quizzes.
3. Add usage reset details as lightweight polish.
4. Consider terminal workflows, BYOK/Ollama, and performance diagnostics as separate advanced work.
