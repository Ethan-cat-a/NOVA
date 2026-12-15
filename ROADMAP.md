# Caelvyr Product Ideas

Collected December 14, 2026. This is a brainstorm backlog, not a committed release plan.

## Direction: Caelvyr Study

Make Caelvyr useful from the material a person is already reading: select text, ask a question, and keep learning without switching apps.

**Current status:** The selected-text Service shipped in 2.6.0, reviewed study-note preparation in 2.7.0, editable DOCX/PDF export in 2.8.0, and the command palette in 2.9.0. The 2.11.0 development branch adds a streaming answer bubble, copied-text entry points in the main app, and a built-in quick-start guide. That work is not released yet.

### 1. Ask Caelvyr about selected text — shipped in 2.6.0

- The **Ask Caelvyr** macOS Service sends selected text into a reviewed prompt composer.
- Selection is read only when invoked; Caelvyr does not monitor the screen or clipboard continuously.
- Service availability depends on whether the source app exposes selected text. Optional Accessibility support or region capture can be explored later if users need broader compatibility.
- **In progress for 2.11.0:** show the answer in a compact streaming bubble beside the pointer instead of switching to the main panel. A copied-text action in the app offers the same bubble when a source app does not expose Services.

### 2. Page or PDF to study notes — shipped in 2.7.0

- Share a page or attach a PDF or document, preview the extracted content, and explicitly send it with a study prompt.
- Generate structured notes, definitions, formulas, examples and self-test questions from user-provided material.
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

## Next update candidates from the latest brainstorm

These are backlog suggestions, not release promises. Mac BYOK/Ollama shipped in 2.10.0; the current Windows executable is still 1.9.0.

1. **Windows 2.0.0 BYOK/Ollama release:** build and publish the standalone Windows app with provider support, then split `app.py` into smaller modules as a separate club contribution.
2. **Ollama model discovery:** query `http://localhost:11434/api/tags` when Ollama is selected and offer installed models in a dropdown instead of requiring a manually typed ID.
3. **Per-mode direct-provider models:** let users choose separate models for Rapid, Precision and Agent to balance speed, capability and hosted API cost.
4. **Local Agent tools for BYOK/Ollama:** move safe tools such as arithmetic and opted-in local document search into the clients so those providers retain useful Agent features offline. Keep permissions and file scope explicit.
5. **README demo GIF:** add a short real workflow showing the menu-bar shortcut, Ollama and reviewed patch flow. Keep release/install instructions and Gatekeeper details accurate.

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

1. Finish and release the selected-text answer bubble, copied-text entry points and quick-start guide.
2. Bring the Windows standalone release up to date, then add Ollama model discovery.
3. Add per-mode model routing, followed by safe client-side Agent tools for direct providers.
4. Add the README demo GIF and continue with optional subject profiles, Socratic quizzes and usage-reset details.
