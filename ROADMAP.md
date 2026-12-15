# Caelvyr Product Ideas

Collected December 14, 2026. This is a brainstorm backlog, not a committed release plan.

## Direction: Caelvyr Study

Make Caelvyr useful from the material a person is already reading: select text, ask a question, and keep learning without switching apps.

**Current status:** The first slice shipped in Caelvyr 2.6.0. Caelvyr 2.7.0 adds reviewed study-note preparation from selected text, screenshots, PDFs and documents. Users can still choose the existing Word export mode for a document file; a direct study-guide export action remains a follow-up. GitHub Actions builds the universal DMG and Sparkle ZIP; the Services menu action has not been exercised locally because this Mac does not have the full Xcode app selected.

### 1. Ask Caelvyr about selected text

- Add an **Ask Caelvyr** macOS Service for selected text, with a compact prompt composer and a preview of what will be sent.
- Offer focused actions: **Explain**, **Simplify**, **Quiz me**, **Make flashcards**, **Define key terms**, and **Give an example**.
- Keep the current global shortcut and add selection-aware behavior only when invoked. Never watch the screen or clipboard continuously.
- Start with macOS Services, which pass selected content through the system pasteboard in apps that expose the service. Some apps may not provide compatible selection data. [Apple: `NSPasteboard`](https://developer.apple.com/documentation/appkit/nspasteboard)
- Consider an optional Accessibility API fallback for more apps. It can read an accessible element’s selected text, but Caelvyr must be trusted as an accessibility client; support varies by app. [Apple: selected-text attribute](https://developer.apple.com/documentation/applicationservices/kaxselectedtextattribute) · [Apple: accessibility trust](https://developer.apple.com/documentation/applicationservices/1460720-axisprocesstrusted)
- For text inside images or nonselectable regions, consider an explicit region-capture and local OCR fallback. Screen capture requires user permission. [Apple: ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit)

### 2. Page or PDF to study notes

- Let the user explicitly share a Chrome page, select a PDF, or attach a document, then preview extracted text before sending it.
- Generate structured notes, definitions, formulas, quiz questions, flashcards, or a DOCX study guide.
- Reuse Caelvyr’s existing document extraction, local OCR, page-sharing, and Word export capabilities.
- Keep the source visible and let the user review the result before saving or sending it elsewhere.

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

### Bring Your Own Key and local Ollama

- Add an advanced provider setting for an OpenRouter key or a local Ollama endpoint.
- Store provider keys only in macOS Keychain and send them directly to the selected provider. Explain that OpenRouter usage may cost money; local Ollama avoids hosted inference charges but needs a compatible local model and sufficient hardware.
- This requires a provider abstraction, streaming and error handling for each backend, and a clear split between Caelvyr’s shared quota and direct provider usage. Treat it as a larger power-user project.

### Selection-to-diff anywhere

- Reuse the selected-text entry point for coding: ask about a selected function, then offer a unified diff for review.
- Keep the diff preview and per-file approval. Do not attempt to edit arbitrary external apps or apply changes without review.
- Scope the first version to text and code selections exposed through Services; add Accessibility support only as an opt-in fallback.

### Page/PDF to DOCX study notes

- This is the strongest near-term follow-up: combine selected text, shared browser pages, PDF/OCR extraction, and existing DOCX export.
- Include a preview, source names, and a separate save action. Do not add paid web search; work from content the user selected or provided.

## Small polish ideas

- A compact keyboard command menu for new chat, mode changes, attachments, and study actions.
- Click a usage meter to see rolling reset times without adding more permanent header content.
- Add small hover actions for **Continue**, **Shorten**, and **Make a task list**.
- Show a concise release summary before update approval.

## Suggested order

1. Ask Caelvyr about selected text with preview and study actions.
2. Turn a selected passage, shared page, or PDF into reviewed study notes and DOCX.
3. Add local subject profiles and optional Socratic quizzes.
4. Add the command menu and usage reset details as lightweight polish.
5. Consider terminal workflows, BYOK/Ollama, and performance diagnostics as separate advanced work.
