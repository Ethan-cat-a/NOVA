# Caelvyr 5.2.0 for Mac by Cometbound — Personalization and Orbit

- **Plus** adds four chat themes, named writing styles, chat folders, icons and backgrounds. Open **Preferences → Personalization** to get started. Plus now stores 50 memory notes.
- **Pro** includes Plus and adds Prismatic, 200 notes and up to four simultaneous Orbit jobs. Choose **Batch documents** in Orbit’s mode menu to process up to eight sources separately.
- **Custom Agents** in Pro can request tools you select. Each call waits for your approval. **Deep Research** compares public excerpts and gives you the sources to check.
- **Owner** includes all perks and an optional early preview of Rapid and Precision working side by side in the task list.
- Free keeps its existing features. Prices, renewal terms and cloud allowances are unchanged. Paid preferences stay on this Mac after expiry.

# Caelvyr 5.1.6 for Mac by Cometbound — Plans & billing

- **Compare plans from chat.** Open **Plans & billing** in the window header or **Plans** in the side drawer. You can also search for billing with ⌘K.
- **Browse before signing in.** See Free, Plus (¥1) and Pro (¥10) together. Sign in to return to the comparison, then choose a plan to open Alipay. Each purchase covers one calendar month with no automatic renewal.
- **Track a payment.** Return from the QR code to check status, resume a pending checkout or review recent orders in History. Caelvyr confirms access after verification. If you’ve paid, refresh before trying again.
- **Reduce Motion** in macOS turns off card movement and hover animations.

# Caelvyr 5.1.5 for Mac by Cometbound — Alipay checkout

- **Buy a cloud plan from your Mac.** Sign in with a verified account, open **Account → Plans**, choose Plus or Pro and scan the QR code with Alipay. Check the merchant and price before paying.
- **Plus costs ¥1** and doubles Free’s five-hour and weekly allowances. Rapid and Precision can give longer replies.
- **Pro costs ¥10** and gives you 10× Free’s weekly allowance with no five-hour cap. Rapid, Precision and Agent can give longer replies.
- **Check payment status** in Plans or review **Recent checkouts**. If you already paid, refresh before trying again. Your next cloud chat also checks for a pending payment.

Each purchase lasts one calendar month and does not renew automatically. Free stays available. Owner access remains unlimited. Short anti-spam limits still apply.

# Caelvyr 5.1.4 for Mac by Cometbound — Cloud plans

- **Compare plans in Account.** Open **Account → Plans** to see Free, Plus and Pro together. Checkout is coming later. You can keep using Free without making a purchase.
- **Plus** will cost ¥1 for 30 days and double both the five-hour and weekly allowances.
- **Pro** will cost ¥10 for 30 days and provide 10× Free’s weekly allowance with no five-hour cap. Pro shows a single weekly meter.
- **Owner access stays unlimited.** Existing refill balances and direct provider settings are unchanged.

Prices are in Chinese yuan. Purchases will not renew automatically. Short anti-spam limits still apply to all plans.

# Caelvyr 5.1.3 for Mac by Cometbound — Ask about what you see

- **Find objects on your Mac.** Attach a photo or clip and ask “What objects can you see?” Check for **On this Mac · No upload**. Apple Vision suggests possible subjects and where they appear. These labels are estimates.
- **Catch more changes in clips.** Caelvyr checks up to 12 tiny previews locally to find changes between similar frames. It still shares at most four samples, with timestamps and no audio. Short events can still be missed.
- **Ask about an app, chart or error.** Press **⌃⇧S**, choose a region and review the text. **Include crop** now works with Cloud Vision and starts off. Editing text leaves pixels visible. Agent offers step-by-step guidance in the bubble without clicking or typing for you.
- **Keep project notes relevant.** In **Memory**, add an optional project name to a note. When memory is enabled, the note goes to the selected provider only when your message mentions that project. Press **⌘K** to find suggested actions for your draft.
- **Handle busy vision models.** The gateway temporarily skips free routes that fail before replying. When a request stalls, Caelvyr can show clearly labeled local observations.

No paid model is required. Free cloud usage limits still apply. An external provider you configure may charge under its own terms.

# Caelvyr 5.1.2 for Mac by Cometbound — Cloud photo and video fixes

- **Read text across frames** — Try “List the captions in each frame in order.” Caelvyr Cloud can read clear English text and numbers directly, with a timestamp for each video sample. It can also identify a clear dominant color.
- **Fewer provider delays** — Other visual questions start with a free vision router. If a provider stalls or accepts only one image, Caelvyr can retry once with the video samples arranged in order on one sheet. Free models can still be busy or rate-limited.
- **Know where the answer came from** — Look for **Cloud extract** on direct gateway results. Caelvyr displays these as plain text and leaves them out of later model requests. **On this Mac · No upload** still works for private local reading.

Video analysis uses up to four frames and excludes audio. Small text and events between frames can be missed.

# Caelvyr 5.1.1 for Mac by Cometbound — Faster photo and video recognition

- **Faster photo and video reading** — Ask “Read the text” or “What is the average color of each frame?” for a reply on your Mac. Look for **On this Mac · No upload**. Video results include sample times.
- **Local fallback** — If a provider times out before answering, Caelvyr can show local observations. These stay out of later model requests. A partial reply stays intact.
- **Cloud vision** — When the first provider stays silent, the gateway can try its free backup after six seconds. The backup still has up to 24 seconds to start.

# Caelvyr 5.1.0 for Mac by Cometbound — Ask about photos and videos

- **Photo questions** — Choose **Analyze photo or video…** under the paperclip, paste an image from that menu or drop a photo in chat. You can still choose local text extraction for screenshots and documents.
- **Inspect on Mac** — Click the preview’s local inspection button to read visible text, check average colors and see possible subjects for each frame. This works before you send anything. If free cloud models are busy or rate-limited, use Inspect on Mac or choose a compatible vision model in Preferences.
- **Video questions** — Preview up to four still frames from an MP4 or MOV. Caelvyr includes their timestamps so you can ask what changed. The samples can miss brief actions. Audio and the original video stay on your Mac.
- **One message at a time** — Check the preview and destination before sending. Visual questions use the selected provider without desktop actions, earlier chats or saved memory. Your question and answer remain in the chat. Reattach the media to ask about the pixels again.
- **Agent reliability** — Self-contained seating and budget checklists with explicit quantities and prices can finish locally. Agent skips repeated checklist labels when a separate answer follows. The matching gateway can recover once from an early provider disconnect before any work arrives. A silent vision request can switch to a second vision model.

# Caelvyr 5.0.7 for Mac by Cometbound — Clearer checklists and more reliable Agent replies

- **Planning.** Short checklists can take a faster route once their items appear. Calculations keep reasoning enabled. Agent can retry once if a short plan receives only a connection or keepalives for 10 seconds.
- **Checklist wording.** Agent keeps phrases like “room and board” together in comma-separated lists. If you correct or exclude an item, Agent can wait for the full answer before displaying a plan.
- **Numbered lines.** Requests for changing values, such as different fruits or the square of each line number, go to the model. Simple fixed labels with accents or emoji can still repeat locally.
- **Homepage searches.** Agent recognizes language pages with or without a trailing slash. A redirect path like /go/ no longer counts as a language, and a guide alone on another domain no longer hides a matching homepage.
- **Public GitHub files.** You can ask for a file by path, repository and revision in ordinary language. Agent can quote a single top-level heading directly or show a labeled excerpt during a temporary model outage.

The cloud update is live. Response times depend on provider load. The 10-second retry applies only before the provider starts work on the reply.

# Caelvyr 5.0.6 for Mac by Cometbound — Earlier checklists and clearer sources

- **Planning.** When you list the items in a standalone checklist request, Cloud Agent can show them immediately while it works on the answer. Other plans use a simpler prompt.
- **Exact text.** For supported requests to repeat a phrase on numbered lines, Caelvyr generates the lines on your Mac. Accents and emoji stay intact.
- **Homepage searches.** Agent recognizes more country domains and language landing pages. When a guide and documentation point to the same domain, it can suggest an unverified homepage and show the source. It still flags ambiguous results.
- **GitHub.** Cloud Agent can read an explicitly named public file at a given revision before asking the model to answer. If the provider stays unavailable, Agent can show the source link and a labeled excerpt.

The cloud update is live. Response times vary with provider load.

# Caelvyr 5.0.5 for Mac by Cometbound — More reliable Agent replies

- **Homepage searches.** For a direct request for a project homepage, Cloud Agent can check the returned links on your Mac. It shows a possible match or tells you when it can’t identify one. A documentation page no longer stands in for a missing homepage on these searches.
- **Checklists.** Shorter instructions help Agent keep the checklist separate from the answer. The matching gateway update requests less reasoning for short, standalone plans and keeps full reasoning for longer conversations.
- **Python repairs.** The gateway can try a quicker answer for simple one-line sums and counts that skip an endpoint. It checks the function signature, operation and input range before accepting the quick fix. Generated code is never executed.
- **Calculator results.** When you explicitly ask for the integer results of several calculator calls in order, the gateway can return them directly.
- **Connection recovery.** If the provider sends no response headers within 15 seconds, the gateway can use its one retry for that turn. Completed tools stay in the conversation.

The cloud update is live. Response times still vary with provider load.

# Caelvyr 5.0.4 for Mac by Cometbound — Faster Agent requests and more precise answers

- **Short requests** like “Translate into Italian: See you tomorrow” can skip tool setup. Standalone checklists also send fewer instructions.
- **Web search** gives project homepages priority when you ask for the official site. Agent uses URLs from the returned results and keeps the existing approval settings.
- **Checklists** stay in the plan view when the model sends a series of task pairs without the outer brackets.
- **Cloud Python repairs** start with a quick attempt on simple functions. Indexing and slicing keep normal reasoning. Caelvyr checks the function signature and looks for unchanged expressions before asking for a revision. It never runs the generated code.
- **GitHub quotes** preserve the original spacing in matching Markdown headings when you ask for an exact copy.

The cloud update is live. Response times still depend on provider load.

# Caelvyr 5.0.3 for Mac by Cometbound — Agent reply fixes

- **Code repairs** get a second check when a one-line Python fix repeats the original expression or drops the function header. Caelvyr checks the text without running your code.
- **Dollar totals** keep the dollar sign when you ask for only a dollar amount, even if the model returns a bare number.
- **Short replies** skip unnecessary tool instructions for supported requests. End a simple text prompt with “No tools.” to keep it in the conversation.
- **GitHub and cloud requests** can recover from more temporary service errors without repeating completed Agent actions.
- **Checklists** appear in the Plan view when a model sends the steps as a flat list of pairs.

# Caelvyr 5.0.2 for Mac by Cometbound — Agent reliability

- **Desktop actions** reach the permission check sooner. Try “List the files in a folder” or “Ask me to share text from Notes”. Caelvyr recognizes common requests on your Mac and keeps the selected access level.
- **Search** handles direct Vaeltrio queries and public web searches. In Unrestricted mode, try “Search the web for Swift programming language”.
- **Approvals** stop a declined or cancelled cloud action locally. If a desktop request has an invalid identifier, Caelvyr rejects it and explains what happened.
- **Streaming** shows cloud replies as text arrives. Short answers no longer have to wait for macOS to inspect a full block of text.
- **Planning** uses one reasoning request for self-contained checklists and budgets. Plans involving outside tools keep the usual approval flow.
- **Code and quotations** get clearer instructions to include the full function and preserve exact wording.

# Caelvyr 5.0.1 for Mac by Cometbound — Faster cloud replies and Git fixes

- **Rapid** starts short replies sooner. Direct summary and translation requests use a reasoning model at the Rapid credit rate. **Precision** uses a different reasoning model to resolve the NVIDIA errors that stopped replies.
- **Agent** can retry a temporary provider failure once before a step produces output. It keeps completed tool results and the original usage reservation.
- **Orbit** can search attachments by filename in cloud Agent mode. The document search also understands numbered chat attachments.
- **Git summaries** work again for a selected repository. Caelvyr can show pending files and the latest commit without changing them.
- **Quick Reply** asks for drafts without extra greetings or signatures. Translation and rewrite instructions emphasize preserving times and identifiers.

The cloud changes apply automatically. Install 5.0.1 for the Git fix and updated Mac instructions.

# Caelvyr 5.0.0 for Mac by Cometbound — Orbit

- Drop PDFs, code, screenshots, text or a folder onto the violet handle. **Orbit** opens in a floating panel. You can also find it with **⌘K**. The main drawer keeps its existing controls.
- Click a source to search the text that will be shared. Auto picks Rapid or Precision. Select Agent yourself when you want tools.
- Run up to two tasks at once while you keep chatting. **Option-click the menu bar icon** to review results, approve a desktop action once or resume a paused answer.
- Switch between personal and project workspaces with separate chats, document folders, memory, instructions, routines and tasks. Existing chats stay in **Personal**.
- Type “Every Friday at 9 am, organize Downloads and summarize this week’s documents” in **Schedules**. Pick the folder and review the plan. Highlights stay on your Mac. File moves need confirmation and can be undone for unchanged files during the session.
- **Privacy** lists recent chat and Orbit activity and provider destinations. Background work pauses across restarts. Schedules catch up once when Caelvyr is open in the right workspace.

# Caelvyr 4.9.0 for Mac by Cometbound — Quick Capture

- Highlight a message, press **⌃⇧Space** and choose **… → Quick Capture** to draft a reminder or calendar event. You can also start from **⌘K**, **Quick tools** or the calendar button on a Smart Clipboard preview.
- Press **⌃⇧M** and try “Remind me to call Sam tomorrow at 3 pm” or “Create event team lunch Friday at noon”. Choose **Review** to check the draft.
- Caelvyr suggests dates on your Mac without AI credits. Check the title, notes and time. Use **Detect date** to try again after an edit.
- Choose a list or calendar and check its account before clicking **Add reminder** or **Add event**. Shared destinations may be visible to others. Closing the draft before you add it saves nothing.

# Caelvyr 4.8.0 for Mac by Cometbound — Smart Clipboard

- Press **⌘K** and search for **Smart Clipboard**. Use the sliders button to enable **⌘⇧V** if you want to open the panel from other apps.
- Preview a clip before using it. Remove tracking parameters from a link, extract an email domain, format code, or isolate an error line. These actions stay on your Mac and use no AI credits.
- Turn on **Keep recent clips** to search up to 50 recent copies. History starts off and clears when you quit or switch it off. Each recent clip expires after 24 hours.
- Pin snippets in this Mac’s Keychain. Choose **Combine** and click clips in the order you want, then copy the result or confirm an insertion in a supported field.
- Smart Clipboard skips marked private items and some likely secrets. Detection can miss sensitive text. Turn history off before copying passwords or codes.

# Caelvyr 4.7.0 for Mac by Cometbound — Routines

- Find **Routines** in **⌘K** or **Quick tools**. Try five editable starters or create your own sequence of up to ten actions.
- Search for a routine by name or press **⌃⇧M** and say **Run meeting prep**. Check the action list before running it.
- Open apps, HTTPS websites and project folders together. Remember approval for simple launch routines on this Mac. Editing a routine clears that approval.
- **Focus mode** opens your workspace and hands off to a named Apple shortcut. Set up the shortcut first and review its actions.
- **Clean downloads** shows where files will go before moving them. Choose a folder, check the list and confirm the moves. Existing files stay in place.
- **Morning briefing** lists remaining events and reminders due today with your permission. Caelvyr prepares the agenda on your Mac without using AI credits.

# Caelvyr 4.6.0 for Mac by Cometbound — Voice Commands

- Press **⌃⇧M** to open Voice Commands. Tap the microphone and speak, or type. Check the transcript and confirm what happens next.
- Try **Open Notes** or **Go to github dot com**. Caelvyr shows the app or website before opening it. These commands use no AI credits.
- Highlight a passage and say **Summarize this**, **Rewrite this** or **Reply to this**. Read and edit the selected text before sharing it. You can also paste the text yourself.
- Ask a question, open **Ask Screen** or say **Write a message about Friday’s meeting** to start a draft. You decide when to send a request.
- If speech recognition stalls after you stop recording, the transcript becomes editable again after six seconds.

# Caelvyr 4.5.0 for Mac by Cometbound — Ask Screen

- Press **⌃⇧S** or find **Ask Screen** in **⌘K**. Choose a window or display on macOS 14 or later. On macOS 13, choose a saved screenshot.
- Drag over an error, message or other detail. Caelvyr reads the region on your Mac. Correct the text, remove sensitive details or use **Copy text** without making a model request.
- Write a question or choose **Explain**, **Fix error** or **Summarize**. Review the question and click **Ask** to get the answer in a bubble.
- Caelvyr Cloud receives text only. With a direct vision model, you can include the crop for this conversation. Image sharing starts off for every capture.
- Ask follow-ups in the bubble or save the text to chat. If you change providers, the bubble stops before sending more of the conversation.

# Caelvyr 4.4.0 for Mac by Cometbound — Quick Reply

- Highlight a message, press **⌃⇧Space** and choose **Reply**. Pick Friendly, Professional, Decline or Custom. Add any details and choose **Draft reply** when you’re ready.
- Starting from scratch? Press **⌘K** in Caelvyr and search for **Write a message**. Turn rough notes into a draft without opening a new chat.
- Edit the result in the bubble. Use **Back** to adjust the tone or **Resume draft** to return to the last version you reviewed.
- Click a text field in another app, then click **Choose field** in the bubble. Check the app name before clicking **Insert**. You stay in charge of sending. **Copy** works without Accessibility access.
- Save writing examples on your Mac. Turn on **Use my style** to include them in one draft request.
- Try the interactive **Quick Reply** example on the welcome screen or search for **Try Quick Reply** in **⌘K**. The example works offline and uses no credits.

# Caelvyr 4.3.0 for Mac by Cometbound — Everyday Intelligence

- Highlight an editable draft and press **⌃⇧Space**. **Rewrite** moves up for messages and everyday text. Use **Style** to try a shorter or more professional version of the original before you replace it.
- Press **⌘K**, type **open Safari**, **go to github.com** or **open file**, then press Return. Caelvyr handles these commands on your Mac.
- **Format clipboard** turns copied text into lists, checklists, Markdown tables or formatted JSON. Edit the preview and choose **Copy result** when you’re ready.
- **File actions** lets you review a rename or move, export extracted text to TXT, DOCX or PDF, or send the reviewed text to your chosen provider for a summary.
- Keep up to 20 **Saved tasks** on this Mac. Search by name in **⌘K** to add one to your draft without sending it.
- **Quick tools** replaces the Study shortcut in the sidebar. Search for **Study** in **⌘K** or open it from **…**. Your subjects and progress stay in place.

# Caelvyr 4.2.0 for Mac by Cometbound — Exam Ready

- In **Learn**, choose **Teach Me Back**. Explain a concept in your own words and get feedback on what you understood and what to try next.
- In **Practice**, choose an optional 5, 10, 15 or 30-minute mock exam. The timer starts when questions appear and keeps running while closed. Unanswered questions count as missed when time runs out.
- In **Review**, set an exam date to see a countdown and a rolling plan for up to seven days. Each subject gets its own plan based on recent topics and mistakes.
- Expand **Mastery map** to see accuracy by topic and prepare another practice exam.
- **Exam readiness** shows your recent practice accuracy after five answers. It uses up to 30 answers and can’t predict your exam result.
- A small streak shows consecutive study days for each subject. Plans, streaks, timers and scores stay on your Mac.

# Caelvyr 4.1.0 for Mac by Cometbound — Study Smarter

- Close Study and choose **Save & Close** to keep one unfinished lesson or exam on this Mac. Click **Resume** when you come back.
- **Daily Review** mixes up to five missed questions and due flashcards. It runs locally and takes about five minutes or less.
- **Mistake Notebook** keeps your last 30 distinct missed questions per subject. Answer one correctly in Daily Review to clear it.
- **Smart Retest** prepares recent mistakes for a fresh practice exam. Review the material and provider before clicking **Create exam**.
- Choose up to 12 pages from anywhere in a PDF, such as **2, 8–11**. The 15,000-character limit still applies.
- Click a cited page in a lesson or graded explanation to read the extracted text. Links appear for pages the model cites from your selection. Check the passage to confirm the answer.

# Caelvyr 4.0.1 for Mac by Cometbound — Study fixes

- Remote Ollama connections now show the server hostname. Custom OpenRouter endpoints also show their actual host.
- Study and attachment previews now flag partial PDFs and show how many pages Caelvyr read. The 12-page and 15,000-character limits are unchanged.
- Longer Tutor conversations keep the opening question and the four most recent complete exchanges in order.
- Practice keeps valid questions when another entry has missing fields or the wrong format.
- Study distinguishes case-sensitive units such as **mW** and **MW** in answer choices, questions, topics and flashcards.
- Removing a subject now leaves matching cards individually labeled and editable. Existing copies keep their answers and review dates.

# Caelvyr 4.0.0 for Mac by Cometbound — Caelvyr Study

- Open **Study** from the sidebar or **⌘K**. Learn, Practice and Review share one resizable window and leave your chat draft in place.
- Select a formula and choose **Formula** for a worked example. Use **… → Practice in Study** to turn a passage into an exam. On macOS 14 or later, **Capture area** lets you crop a diagram and check the recognized text before sending.
- Choose **Tutor** for one question at a time or **Explain** for a walkthrough. Each subject has its own optional notes and adapts to your recent answers.
- Generate 3, 5 or 10 multiple-choice questions from a topic, PDF, Word document or passage. Grading runs on your Mac using an AI-generated answer key. Check important answers against your source.
- Save missed questions as flashcards and revisit topics from **Review**. Existing flashcards keep their schedules and can move into subject decks.
- Caelvyr Cloud receives text only. With a compatible direct vision model, you can opt in to sending the image too. Study leaves Agent tools off.

# Caelvyr 3.9.0 for Mac by Cometbound — Speed and reliability

- Press **⌃⇧Space** to see Quick Actions while Caelvyr reads the selection. The bar stays where you invoked it. Close it to discard a pending result.
- Chat and Ask Caelvyr show the first text immediately, batch fast bursts and skip extra waiting when replies arrive slowly. Caelvyr prepares saved chats in the background after the menu and drawer handle appear.
- If an ordinary reply stops partway through, choose **Continue reply** in chat or **Continue** in the bubble. Caelvyr keeps the partial answer and requests the rest from the same provider. This uses another request and never replays Agent tools.
- Connection errors now suggest what to check. When a provider supplies a numeric retry delay, Caelvyr can show how long to wait.
- Expand **Preferences → General → Performance** for local first-text timing, network timing, connection reuse and memory usage. The chat header stays the same.

# Caelvyr 3.8.0 for Mac by Cometbound — Custom Quick Actions

- Highlight text, press **⌃⇧Space** and open **… → Customize Quick Actions**. Pin your favorites to any of the three buttons. Leave a spot on **Automatic** for suggestions based on the text.
- Choose **New** to write a reusable prompt or try **Exam notes**, **Simplify**, **Code review**, **Warm reply** or **Line edit**. Set **Suggest for** to choose when your action can appear automatically.
- Optional **Control–Shift–1** through **Control–Shift–9** shortcuts send the live selection straight to your saved AI provider. They start off. If you change provider settings, shortcuts show a preview until you confirm the change.
- Your prompts and pins stay in Mac preferences. Suggestions run locally. Running a custom action sends its prompt and the selected text to your provider and opens the answer bubble without running Agent tools.

# Caelvyr 3.7.0 for Mac by Cometbound — Flashcards

- Select a passage, press **⌃⇧Space**, then choose **… → Make flashcards**. You can also copy the passage and use the lightning button. Check up to five suggested cards in the bubble and save the ones you want.
- In Caelvyr, press **⌘K** and choose **Flashcards**. Try to recall the answer before revealing it. Rate each card to schedule the next review. Missed cards return in 10 minutes.
- Use **All cards** to edit or delete a card. Saved cards and review dates stay on this Mac. Generation uses your chosen AI provider, and review works offline.
- The existing chat layout and three Quick Actions suggestions stay the same. There are no new notifications or permanent study controls.

# Caelvyr 3.6.1 for Mac by Cometbound — A new look for chat

- Chat, the side drawer and the welcome screen now share the violet buttons, lavender outlines and white reading area from Quick Actions.
- The compact mode picker leaves more room for messages. The composer groups attachments, documents and Send in one rounded field.
- The sidebar shows cleaner chat previews. Use **Find an action** or **⌘K** to open the command palette.
- Account, Preferences, Memory, document review, Agent controls and the Quick Start Guide use the same colors. Your permission choices and keyboard shortcuts stay the same.

# Caelvyr 3.6.0 for Mac by Cometbound — Quick Actions

- Highlight text and press **⌃⇧Space** (Control–Shift–Space) to bring up Quick Actions in supported apps with existing Accessibility access. You can also use **Services → Ask Caelvyr About Selection** or copy text and click the purple lightning button. Both alternatives work without Accessibility.
- Choose from three suggestions or open **…** for all ten actions. Caelvyr ranks suggestions on your Mac. The selected text goes to the displayed provider only after you choose an action.
- Review a rewrite, grammar fix or translation beside the original. In supported editable fields opened with the shortcut, click **Replace** for a plain-text edit. **Undo edit** is available briefly while the same field and inserted text are still available. Copy works independently.
- Rapid handles short edits, summaries and reply drafts. Explain, Quiz me and Debug respect Precision. Quick Actions never use Agent tools or chat memory.
- Cloud replies can show the first complete character sooner. Caelvyr processes incoming text away from the interface and formats the completed answer once.

# Caelvyr 3.5.0 for Mac by Cometbound — Memory

- Press **⌘K** and choose **Memory** to add personal notes. Memory starts off. Enable it to send checked notes to your chat provider. The violet count shows how many are active. Use pause to skip one message.
- Try **Explain simpler** or **Quiz me** in Ask Caelvyr. **Save to chat** keeps the selection and follow-ups on this Mac. Bubbles use no memory or computer tools and use Rapid when Agent is selected.
- Hover over a reply to **Shorten** it or **Continue** without losing your draft.
- New messages fade in and violet dots show when Caelvyr is thinking. Reduce Motion keeps these effects still.

Mac build 81.

# Caelvyr 3.4.2 for Mac by Cometbound

- The **New chat** button in the sidebar now stays violet when you switch apps. Its white pencil icon and label match the other violet controls.

Mac build 80.

# Caelvyr 3.4.1 for Mac by Cometbound

- Look for the new comet with tilted eyes and a star in the Dock, menu bar and chat.
- Copy a passage and click the purple lightning bolt in the header or **Ask Caelvyr** on the welcome screen. Hover over the button to light up the bolt. Reduce Motion keeps it still.
- The answer bubble has a violet outline, a white reading area and a clearer focus ring for follow-up questions.
- Fixed paragraph breaks disappearing in the answer bubble.

Mac build 79.

# Caelvyr 3.4.0 for Mac by Cometbound — Violet Pulse

- The drawer handle now has a violet gradient. Pull the same handle to open the drawer or push it back to close.
- The avatar’s eyes glow violet while Caelvyr replies. The Agent activity dot pulses while a reply is in progress. Reduce Motion keeps these highlights steady.
- Look for lavender behind the current mode and selected chat. The command palette uses lavender to highlight the current choice.
- Send, Ask and Steer turn violet when ready. Stop stays dark so you can tell it apart at a glance.

The chat stays white with dark text. The menu bar icon and the owner’s purple lightning meter keep their existing appearance.

Mac build 78.

# Caelvyr 3.3.0 for Mac by Cometbound

- Open Plan during an Agent reply to see the task checklist. Compatible models can suggest steps without a separate planning request. Check off items as you review them.
- Follow local tool requests, approvals, results and interruptions in a live timeline. Reopen Plan & activity under a reply during the same session.
- Type a correction and choose Steer or press ⌘Return. Caelvyr keeps the partial reply and starts a new request in the same chat. This can use additional credits. Reattach files if needed.
- Stop cancels remaining steps. Both Stop and Steer disconnect the pointer, clear remembered approvals and return Agent to Safe. Completed actions stay in place.

Rapid, Precision, Word drafts and project patch reviews keep their existing controls.

Mac build 76.

# Caelvyr 3.2.2 for Mac by Cometbound

- The pointer stays off when you first select Unrestricted. You can search the web without granting Accessibility. To control apps, select one or all supported apps in the Pointer menu.
- Caelvyr checks existing Accessibility access silently. If it’s missing, use Request Accessibility Access and then Recheck. Only the request button asks macOS for permission.
- The closed drawer waits to load chat history. Opening it repeatedly no longer refreshes account usage every time. Temporary network failures during a session refresh no longer sign you out.
- The first piece of a reply appears immediately. Scrolling up pauses automatic following. Click Latest to catch up. Chat backups during streaming now encode in the background.
- The avatar blinks while replying. The drawer snaps open at halfway. Reduce Motion turns off blinking and drawer animations.
- Update messages explain download, verification and installation failures. Canceling an update clears the checking indicator.

macOS can still require fresh approval after an ad-hoc signed update. Chat and web search work with the pointer off.

Mac build 74.

# Caelvyr 3.2.1 for Mac by Cometbound

- Look for the new black-and-white Caelvyr icon with tilted eyes and a small star in the Dock, chat and Ask Caelvyr.
- The menu bar now shows just the logo. It adjusts to light and dark backgrounds. Click it to open the drawer as before.
- You’ll see “by Cometbound” in the sidebar, About Caelvyr and Quick Start. The app name, saved chats and update settings stay the same.

Mac build 73.

# Caelvyr 3.2.0 for Mac — Apps and web search

- Chat, the drawer and Ask Caelvyr now use a white background with black accents. The Agent pointer has a contrasting white rim, and the animated owner meter stays purple.
- Unrestricted stays on across replies in the current chat. Use Stop or Reset, switch chats or providers, leave Agent or quit to return to Safe.
- Choose All supported running apps to switch by name without reopening the picker. You can still choose one app or leave the pointer off. Password managers, system security windows and terminals have restrictions.
- Ask Agent to search the public web through Vaeltrio Search without opening a tab. Search works with the pointer off, including when using local AI. Queries go to the search service and results go to your provider.
- Each reply starts with fresh control IDs. Switching apps invalidates old targets. Ordinary clicks outside the supported navigation and Calculator actions still require approval.

The pointer remains experimental. Accessibility permission is required for pointer use. Live clicks and scrolling with Accessibility enabled still need testing.

Mac build 72.

# Caelvyr 3.1.0 for Mac — Computer access

- Choose Caelvyr Agent and click Safe below the mode selector. Choose a running app to connect the blue pointer. Pointer access starts off.
- Safe asks about each pointer step. Medium can move and scroll automatically. Unrestricted can also share control labels, select native tabs and press supported Calculator keys for one reply. Other clicks require approval.
- Use Stop on the floating bar to interrupt the task. Your own mouse stays free. Changing chats, changing providers and leaving Agent disconnect the pointer.
- The pointer uses macOS Accessibility. It works with named buttons, links, tabs and scroll areas in a standard window. It skips text fields and dialogs. Control names can include personal information.
- Tool activity distinguishes automatic steps from manual approvals. Each follow-up may consume additional provider tokens or credits.

Mac build 71.

# Caelvyr 3.0.0 for Mac — Complete Agent

- Review each desktop request in the chat. See the action, details and provider before choosing Allow once or Deny.
- Search in a new Vaeltrio tab or summarize the current page with Vaeltrio 2.2.1. Edit the excerpt before sharing it.
- Inspect a folder you choose with four fixed read-only commands. Review the output before sending it to your AI provider.
- Open an app you choose, paste text from another app or copy an editable draft. You control the final paste and send.
- Find prompt starters and reset chat permissions under the paperclip → Agent tools and permissions. Only calculations, attachment searches and public GitHub reads can be remembered for a chat.

Desktop requests depend on model support. Follow-ups can use additional credits or provider tokens.

Mac build 70.

# Caelvyr for macOS Version 2.17.0 (2026-12-19)

- Adds text and voice follow-ups to the floating Ask Caelvyr answer bubble.
- Requests microphone and speech-recognition permissions only when the user taps the microphone.
- Prefers on-device recognition when supported; keeps transcripts editable and requires a separate Ask action before sending them to the selected AI provider.
- Bumps the Mac marketing version to 2.17.0 and build number to 69.

# Caelvyr for macOS Version 2.15.0 (2026-12-18)

- Adds approval-gated Agent tool calls for direct providers: local calculations, attached-document search, public GitHub reads, Google Search in Chrome, and current Chrome page reading.
- Shows the requested tool and exact arguments before it runs; grants can last for one use or the current chat only.
- Keeps tool access read-only and denies shell execution, file changes, private GitHub access, and GitHub writes.
- Bumps the Mac marketing version to 2.15.0 and build number to 67.

# Caelvyr for macOS Version 2.14.0 (2026-12-18)

- Adds separate model IDs for Rapid, Precision and Agent with OpenRouter, OpenAI-compatible providers, and Ollama.
- Carries existing shared model settings into all three modes; blank Precision or Agent settings fall back to Rapid.
- Routes CS Agent and Word Doc requests through the Agent model.
- Bumps the Mac marketing version to 2.14.0 and build number to 66.

# Caelvyr for macOS Version 2.13.0 (2026-12-18)

- Adds installed Ollama model discovery and a refreshable model picker in provider settings, while preserving manual model entry as a fallback.
- Changes the Mac chat canvas to the native text background, which is pure white in light appearance and remains readable in dark appearance.
- Bumps the Mac marketing version to 2.13.0 and build number to 65.

# Caelvyr for Mac 2.12.0 · Vaeltrio integration

With Vaeltrio 2.0 in front, press ⇧⌘Space to review the active tab title, address and selection. Other apps keep the usual drawer shortcut.

- Press ⌘K in Vaeltrio and search for Caelvyr to explain a passage in the floating bubble, draft a study guide or prepare a project patch.
- Edit the excerpt before sharing. The bubble asks before sending it to your configured provider. Study guides open as drafts with DOCX and PDF export.
- Browser patch requests start with no files selected. Review your files and the proposed diff before applying changes. Caelvyr checks for stale files and changed branches on standard Git checkouts.

Requires macOS 13 or later. The universal app is ad-hoc signed and has no Apple notarization. macOS may ask for approval.

# Caelvyr for macOS Version 2.11.0 (2026-12-15)

- Shows selected-text answers in a compact, animated speech bubble that streams beside the pointer without opening the main panel.
- Adds **Ask Caelvyr** for copied text to the welcome card, app menu, overflow menu and ⌘K command palette.
- Adds a built-in Quick Start Guide and first-run tip for selected text, copied text, shortcuts, providers and updates.
- Keeps quick answers temporary and uses the active provider and response mode; copying an answer is explicit.
- Bumps the Mac marketing version to 2.11.0 and build number to 63.

# Caelvyr for macOS Version 2.10.0 (2026-12-15)

- Adds provider selection for Caelvyr Cloud, OpenRouter, OpenAI-compatible custom endpoints, and local Ollama.
- Stores hosted-provider keys in macOS Keychain, keeps separate keys per provider, and sends direct-provider requests without routing keys or prompts through Caelvyr Cloud.
- Streams OpenAI-compatible chat completions and adds a connection check; direct providers bypass Caelvyr Cloud quotas and refill credits.
- Replaces the Cloud usage meter with a compact BYOK or Local provider badge and explains that Cloud-only agent plugins are unavailable on direct providers.
- Uses the selected model ID for Rapid, Precision and Agent when a direct provider is active.
- Bumps the Mac marketing version to 2.10.0 and build number to 62.

# Caelvyr for macOS Version 2.9.0 (2026-12-15)

- Adds a searchable **⌘K command palette** for starting chats, switching modes, attaching sources, preparing study notes, and enabling Git or document context.
- Supports keyboard navigation, Return to run a command, Escape to close, and a compact overlay that does not add permanent controls.
- Bumps the Mac marketing version to 2.9.0 and build number to 61.

# Caelvyr for macOS Version 2.8.0 (2026-12-15)

- Adds a reviewed study-guide flow for selected text, screenshots, PDFs, Word files and text documents; sending remains an explicit user action.
- Lets users edit the generated guide, choose a filename and export a formatted `.docx` or `.pdf`.
- Formats Markdown headings, lists, emphasis and code blocks in both document formats.
- Bumps the Mac marketing version to 2.8.0 and build number to 60.

# Caelvyr for macOS Version 2.7.0 (2026-12-15)

- Adds **Create study notes** to the reviewed context preview for selected text, screenshots, PDFs, Word files and text documents.
- Prepares a structured study prompt and queues the reviewed source; nothing is sent until the user submits the message.
- Lets the owner generate single-use refill codes in four sizes and copy them to share with friends.
- Lets guest and signed-in profiles redeem a code; refill tokens are used automatically when the five-hour or weekly quota is reached.
- Connects the Mac app to the deployed token-budget and refill RPCs while keeping usage displays percentage-based.
- Bumps the Mac marketing version to 2.7.0 and build number to 59.

# Caelvyr for macOS Version 2.6.0 (2026-12-15)

- Adds **Ask Caelvyr About Selection** to macOS Services for highlighted text in compatible apps.
- Opens Caelvyr with a study prompt and a text preview; the selection is sent only after you add it to the message and submit.
- Limits selected text to 15,000 characters and needs no Accessibility or screen-recording permission.
- Bumps the Mac marketing version to 2.6.0 and build number to 58.

# Caelvyr for macOS Version 2.5.1 (2026-12-14)

- Renames the macOS Xcode project, shared scheme, app bundle, source folder and app icon asset to Caelvyr.
- Sets the Finder and Dock app name to Caelvyr, so the app hover label uses the rebrand.
- Keeps the existing bundle identifier, sign-in callback and server RPC names so saved profiles and account access continue to work.
- Keeps the rolling 5-hour and 7-day weighted usage limits, and presents them as separate compact usage meters.
- Preserves the existing Sparkle update path for users with the older app bundle name.
- Bumps the Mac marketing version to 2.5.1 and build number to 57.

# Caelvyr for macOS Version 2.5.0 (2026-12-14)

- Replaces the daily request allowance with rolling limits of 120,000 weighted tokens per 5 hours and 600,000 per 7 days.
- Counts input and output token estimates, with Rapid at 1×, Precision at 1.5× and Agent at 2×.
- Shows percentage used and gradual expiry times; the UI never displays exact remaining token counts.
- Creates a private guest session on first chat, keeps the owner unlimited, and releases reservations after failures or cancellations.
- Checks the quota service before every chat; requests pause when Supabase is unavailable rather than bypassing the limits.
- Stores request usage metadata in a private ledger without saving prompts or replies. NOVA V8 token counts are estimated from text length.
- Adds a white-tinted owner card with a glowing purple infinity bar and animated lightning bolt.
- Bumps the Mac marketing version to 2.5.0 and build number to 56.

# Caelvyr for macOS Version 2.4.0 (2026-12-14)

- Adds a compact daily credits meter beside the mode selector and a detailed remaining-credit bar in the account panel.
- Displays the remaining balance and UTC reset time; each sent request uses one credit, with 25 credits per day for guest and regular profiles.
- Shows the owner profile as unlimited and checks quota authorization before sending each request.
- Keeps chat on NOVA V8 when Supabase is unavailable and labels the balance as offline.
- Adds a read-only `nova_copilot_credit_status()` RPC so balance refreshes do not consume credits.
- Bumps the Mac marketing version to 2.4.0 and build number to 55.

# Caelvyr for macOS Version 2.3.0 (2026-12-14)

- Adds a Codex-style full workspace with a searchable chat sidebar, new chat action, recent conversation previews, rename and delete controls.
- Adds quick access to project patching, My Documents, Git status, Word document mode, Xcode, Chrome and Google handoffs.
- Adds a collapsible chat sidebar while preserving the one-click switch between the resizable window and compact side drawer.
- Enlarges the window workspace and keeps it resizable with native macOS full-screen support.
- Bumps the Mac marketing version to 2.3.0 and build number to 54.

# Caelvyr for macOS Version 2.2.2 (2026-12-14)

- Connects chat directly to the NOVA V8 API without requiring a Supabase guest session; account sign-in remains optional and separate.
- Adds a resizable, full-screen-capable Caelvyr window with a one-click switch back to the side drawer.
- Adds window and drawer choices to the app's Window menu.
- Bumps the Mac marketing version to 2.2.2 and build number to 53.

# Caelvyr for macOS Version 2.2.1 (2026-12-14)

- Restores the original NOVA V8 API as the primary chat route, with the Caelvyr gateway as a fallback for connectivity, missing-route and server failures before any reply appears.
- Shows request failures with a red status and lets you click the status to read the actual error.
- Replaces the cramped title with a single-line Caelvyr brand header.
- Adds a compact model-style selector for Caelvyr Rapid, Caelvyr Precision and Caelvyr Agent while retaining the existing API mode tokens.
- Bumps the Mac marketing version to 2.2.1 and build number to 52.

# Caelvyr for macOS Version 2.2.0 (2026-12-14)

- Rebrands the Mac app, menu bar, drawer, account screens and assistant identity as Caelvyr.
- Keeps the current bundle ID, Sparkle signing identity, OAuth callback, local conversation keys and gateway addresses so existing NOVA installs retain their data and update path.
- Uses the Caelvyr display name on fresh DMG installs; keeps the abstract blue star app symbol.
- Bumps the Mac marketing version to 2.2.0 and build number to 51.

# Caelvyr for Windows Version 1.8.0 (2026-12-14)

- Rebrands the Windows app, tray, account screens, Explorer handoff and assistant identity as Caelvyr.
- Renames the standalone executable and release asset to Caelvyr while preserving existing profile data.
- Bumps the Windows source version to 1.8.0.

# Caelvyr for macOS Version 2.0.3 (2026-12-13)

- Retries the backup NOVA V8 hostname when DNS cannot resolve the primary gateway, for both connection checks and chat.
- Shows a clearer network message if neither gateway hostname resolves.
- Uses build number 50 so Sparkle can install this fix over 2.0.2 build 49.

# Caelvyr for macOS Version 2.0.2 (2026-12-12)

- Rolls back the Mac app implementation to the last released 2.0.x code line.
- Restores the hosted NOVA V8 request route and compact composer from 2.0.1.
- Removes local GPU routing in this rollback.
- Uses build number 49 so Sparkle can offer this rollback over build 48.

# Caelvyr for macOS Version 2.1.2 (2026-12-12)

- Detects empty or failed model streams instead of showing a blank successful reply.
- Retries the backup NOVA V8 gateway when the first route returns no reply text.
- Converts upstream OpenRouter stream errors into useful NOVA error responses.
- Refreshes owner access before model routing and detects the model served by the local GPU.
- Allows the local GPU launcher to select a fine-tuned model file and alias through environment variables.
- Bumps the Mac marketing version to 2.1.2 and build number to 48.

# Caelvyr for macOS Version 2.1.1 (2026-12-12)

- Keeps an empty message composer compact; it grows with the draft and the resize handle expands it when requested.
- Skips local GPU inference unless the local health check succeeds, so a stopped GPU does not delay hosted chat.
- Retries the backup NOVA V8 hostname after DNS, connection, timeout or server errors, only before reply text has been shown.
- Bumps the Mac marketing version to 2.1.1 and build number to 46.

# Caelvyr for macOS Version 2.1.0 (2026-12-12)

- Uses the current NOVA V8 endpoint and lets the owner use the private local GPU for supported modes, with hosted fallback when it is unavailable before a reply starts.
- Sets NOVA's identity consistently as NOVA AI, the NOVA Intelligence assistant created and developed by Ethan, without provider names in introductions.
- Enables background download and installation of verified Sparkle updates.
- Adds the resizable composer, per-chat draft recovery and next-message context chips introduced during 2.0.x development.
- Bumps the Mac marketing version to 2.1.0 and build number to 45.

# Caelvyr for macOS Version 2.0.1 (2026-11-30)

- Fixes the chat composer becoming unusually narrow: the document/Git and attachment menus now stay at icon width, and the message field receives the remaining row space.
- Keeps the message field expandable to five lines for longer prompts.
- Bumps the Mac marketing version to 2.0.1 and build number to 43.

# Caelvyr for macOS Version 2.0.0 (2026-11-19)

- Restores the valid UTF-8 Swift source in the published release tree and builds the universal app sequentially to avoid Xcode runner stalls.
- Adds an opt-in CS Agent project-patch workflow. Choose a folder, inspect and select up to 12 bounded source files, then ask NOVA to propose a unified diff.
- Validates that proposed changes apply to the exact selected files and rejects additions, deletions, renames, unsafe paths and stale file contents.
- Shows each file diff with an unchecked approval control; applying requires a separate confirmation, saves backups in Application Support and rechecks files before writing.
- Keeps project files out of requests until the user selects the files and asks for a patch. The app does not run shell commands, builds or tests, and does not commit or push.
- Bumps the Mac marketing version to 2.0.0 and build number to 42.

# Caelvyr for Windows Version 1.7.0 (2026-11-18)

- Adds a keyboard-first **Ctrl+K** command palette with filtering, arrow-key navigation and Enter-to-run actions.
- Remembers per-monitor panel placement inside the monitor work area and supports a default chat mode per foreground app.
- Adds keyboard-accessible text scaling and a Word handoff for any reply; review the document, choose a style, save it and open it with the default `.docx` app.
- Adds a project patch workflow that sends only selected project context, shows a unified diff, allows approval per file, rechecks file contents, saves backups and never runs commands.
- Adds a **Copy code** action for fenced code in responses and improves the terminal helper's copyable PowerShell suggestions.
- Bumps the Windows source version to 1.7.0 and publishes the standalone EXE in the Windows release.

# Caelvyr for Windows Version 1.6.0 (2026-11-18)

- Adds an optional per-user File Explorer **Send to NOVA** action for supported files, with a text preview before attaching.
- Adds bounded, read-only project-folder context and an opt-in terminal-error explainer that suggests steps without executing commands.
- Adds Clean, Report, Study guide and Meeting notes styles to the reviewed Word export flow.
- Preserves saved sign-in and guest profiles when session refresh fails because of a temporary connection or service error.
- Bumps the Windows source version to 1.6.0. The published Windows download remains 1.5.3 until a 1.6.0 release is built and published.

# Caelvyr for macOS Version 1.9.0 (2026-11-17)

- Remembers the drawer handle’s vertical placement independently on each display and migrates the existing saved position to the current display.
- Coalesces streaming auto-scroll requests to at most 30 updates per second while keeping response text streaming as before.
- Bumps the Mac marketing version to 1.9.0 and build number to 41.

# Caelvyr for macOS Version 1.8.0 (2026-11-15)

- Keeps the attached drawer tab above other app windows, including while the drawer is open.
- Adds an explicit **Hide NOVA Drawer Handle** action. The tab stays hidden until you choose **Show NOVA Drawer Handle** or reopen NOVA from the menu bar.
- Removes the redundant pin control now that the drawer remains available above other windows by default.
- Includes version-specific release notes in the signed Sparkle feed so the update prompt and **What’s New** preview explain each update; links to full notes when NOVA is already current.
- Bumps the Mac marketing version to 1.8.0 and build number to 40.

# Caelvyr for macOS Version 1.7.9 (2026-11-15)

- Adds a clearer cyan-blue tint and brighter grip marks to the frosted drawer handle.
- Softens the assistant panel's outer corners with a continuous macOS-style edge, subtle outline and shadow while keeping the handle attached.
- Bumps the Mac marketing version to 1.7.9 and build number to 39.

# Caelvyr for macOS Version 1.7.8 (2026-11-15)

- Replaces the wide avatar grip with a slim, translucent macOS-style pull tab; keeps a small direction arrow and simple grip marks.
- Anchors dragging to the screen pointer to stop the panel from shaking while it follows the pull.
- Snaps to the nearest open or tucked position on release, with the halfway point favoring open so the panel remains visible.
- Bumps the Mac marketing version to 1.7.8 and build number to 38.

# Caelvyr for macOS Version 1.7.7 (2026-11-15)

- Replaces the separate edge launcher and chat windows with one drawer window and an attached grip.
- Keeps the grip visible while tucked away; dragging left reveals the panel and dragging right tucks it back. Clicking the grip also toggles the drawer.
- Bumps the Mac marketing version to 1.7.7 and build number to 37.

# Caelvyr for macOS Version 1.7.6 (2026-11-15)

- Attaches the edge grip to the open assistant drawer so it moves with the panel.
- Lets users push the connected grip right to slide the drawer back in; restores the grab tab at the screen edge when tucked away.
- Bumps the Mac marketing version to 1.7.6 and build number to 36.

# Caelvyr for macOS Version 1.7.5 (2026-11-15)

- Makes the edge launcher drag reliably by separating its tap action from the parent drag gesture.
- Shows the assistant drawer following the pull, snaps it flush against the launcher after a short intentional swipe, and lets users pull right to tuck it away.
- Bumps the Mac marketing version to 1.7.5 and build number to 35.

# Caelvyr for macOS Version 1.7.4 (2026-11-15)

- Keeps the draggable side launcher visible at the screen edge while the assistant panel is open or closed, reserving space so it does not cover the chat.
- Reasserts the launcher after startup, app activation and display changes; keeps a visible recovery command in the Window menu.
- Lets the edge avatar toggle the assistant panel, and retains the 1.7.3 launcher drag and owner-access recovery improvements.
- Bumps the Mac marketing version to 1.7.4 and build number to 34.

# Caelvyr for macOS Version 1.6.8 (2026-11-14)

- Adds read-only GitHub access for searching public repositories and reading public files, issues and pull requests; private repositories and write operations are not supported.
- Keeps Google Search as a user-triggered handoff to Chrome and removes paid hosted web-search calls.
- Streams CS Agent text as soon as it arrives instead of waiting for tool rounds to finish; batches display updates and saves history periodically to reduce typing and scrolling lag.
- Uses the system label color for live replies to prevent the brief white-text flash in light appearance.
- Keeps Word document creation and fill-in requests in the existing review-before-save flow.
- Bumps the Mac marketing version to 1.6.8 and build number to 28.

# Caelvyr for macOS Version 1.6.7 (2026-11-14)

- Fixes startup crashes on ad-hoc signed builds by not enabling the Hardened Runtime's library validation for the embedded Sparkle framework.
- Adds a repeatable macOS packaging script that preserves Sparkle's nested helper signatures and verifies the app bundle signature.
- Bumps the Mac marketing version to 1.6.7 and build number to 27.

# Caelvyr for Windows Version 1.5.3 (2026-11-14)

- Fixes startup failure caused by Tk parsing the space in `Segoe UI` as a font-size separator.
- Bumps the Windows client to 1.5.3.

# Caelvyr for macOS Version 1.6.6 (2026-11-14)

- Combines Coding, Word Doc and Agent into one CS Agent mode; existing chats in those modes migrate automatically.
- Adds project-source file search and an optional, read-only Git summary from a folder the user selected.
- Adds a per-reply Word export option, reviewed Chrome page import, Google Search handoff to Chrome, and open-in-Xcode/Microsoft Word actions.
- Restricts Google Chrome reading to the current tab after an explicit action and a local text preview; macOS Automation permission is requested by the OS.
- Bumps the Mac marketing version to 1.6.6 and build number to 26.

# Caelvyr for macOS Version 1.6.5 (2026-11-14)

- Adds an opt-in Agent mode powered by Nemotron 3 Ultra with a bounded OpenRouter tool-call loop.
- Adds a modular server-side plugin registry with calculator and selected-document search tools; it cannot access unselected files, modify files, run shell commands or control other apps.
- Limits each agent reply to two tool rounds and four executed tool calls, and keeps generated reasoning out of the visible response.
- Routes Hard Thinker to NVIDIA Nemotron 3 Ultra and improves 429 messages to distinguish provider capacity from OpenRouter rate limits where metadata is available.
- Bumps the Mac marketing version to 1.6.5 and build number to 25.

# Caelvyr for macOS Version 1.6.0 (2026-11-10)

- Adds an optional My Documents library: choose folders once, then explicitly enable a one-message search when you want NOVA to use them.
- Searches PDFs, Word documents, RTF, Markdown and plain-text files locally, ranks matches against the question, and sends at most four short excerpts only for that opted-in request.
- Keeps document text out of saved chat history; replies show the existing collapsed source-details disclosure for the files used.
- Adds persistent, user-selected folder bookmarks for the macOS app sandbox.
- Bumps the Mac marketing version to 1.6.0 and build number to 24.

# Caelvyr for macOS Version 1.5.6 (2026-11-10)

- Adds a collapsed source-details disclosure under replies to requests with attached files, showing their exact filenames and PDF pages included in the extracted text.
- Asks NOVA to cite only filenames and PDF page labels present in the supplied material; it does not invent external citations.
- Bumps the Mac marketing version to 1.5.6 and build number to 23.

# Caelvyr for macOS Version 1.5.5 (2026-11-09)

- Reuses one long-lived URLSession connection pool for Mac chat and Supabase account traffic, and records privacy-safe DNS, TCP, TLS and first-byte timings.
- Keeps HTTPS sockets and TLS sessions pooled for Supabase and the NOVA V8 upstream on warm gateway instances; enables Vercel Fluid Compute and reports gateway stage timings.
- Bumps the Mac marketing version to 1.5.5 and build number to 22.

# Caelvyr for macOS Version 1.5.4 (2026-11-07)

- Fixes owner-code entry with a visible **Paste** button that reads clipboard text directly while keeping the code masked.
- Fixes the production gateway's `/api/chat` route by deploying from the `nova-copilot-gateway` project directory.
- Bumps the Mac marketing version to 1.5.4 and build number to 21.

# Caelvyr Version 1.5.2 (2026-11-07)

- Makes account sign-in optional. Chat starts a Supabase guest profile automatically; existing Google and email/password sign-in remain available.
- Enforces 25 chat requests per UTC day and 10 per minute for guest and regular profiles. The owner profile keeps unlimited daily use with a 30-per-minute cap.
- Adds a one-time owner access code that attaches unlimited owner status to the current NOVA profile without placing the code in the public app source.
- Bumps the Mac build number to 20 and both clients to version 1.5.2.
- Guest allowances are associated with a device profile. Clearing saved app data can create a new profile and a new allowance.

# Caelvyr Version 1.5.1 (2026-11-06)

- Removes self-service email/password account creation from the Mac and Windows clients. Email/password remains available for existing accounts.
- Keeps Google sign-in as the simple path to an existing account, including the precreated owner account when the verified Google email matches.
- Bumps the Mac build number to 19 and both clients to version 1.5.1.
- No shared owner login code is embedded in the public app; the owner account remains protected by Google authentication or its existing password.

# Caelvyr Version 1.5.0 (2026-11-06)

- Adds email/password account creation and sign-in. Chat requires a verified email address.
- Stores Mac sessions in Keychain and Windows sessions with Windows DPAPI encryption.
- Enforces chat limits server-side: 25 messages per UTC day and 10 per minute for regular accounts; the designated verified owner account has unlimited daily use and a 30-per-minute burst cap.
- Adds a separate streaming gateway that checks the Supabase account and quota, then forwards the existing NOVA V8 response unchanged.
- Email confirmation and Supabase Auth rate protections reduce sign-up abuse. Cloudflare Turnstile is not configured; it needs site and secret keys. General sign-ups also need a custom SMTP sender before launch because Supabase’s built-in sender is restricted.
- The production gateway is deployed. Existing older app versions continue using the legacy endpoint until the authenticated clients are distributed.

# Caelvyr Version 1.4.8 (2026-11-06)

- Keeps new replies in view while you’re at the bottom and adds a **Latest** button after you scroll up.
- Preserves the next message draft when retrying a failed or regenerated response.
- Shows a brief **Copied** confirmation after copying an answer or code block.
- Keeps the Caelvyr name on two lines in the compact panel header.

# Caelvyr Version 1.4.7 (2026-11-06)

- Lightens the conversation canvas so it matches the normal panel background around messages.

# Caelvyr for Windows Version 1.4.2 (2026-11-05)

- Updates the Windows edition to the current 1.4.2 feature line.
- Adds visible thinking/writing status, a labeled Stop control, Copy and Try again for responses.
- Adds Word Doc mode with `.docx` import, editable draft review and `.docx` export.
- Adds reviewed text import for Word files and selectable-text PDFs, plus previewed summarize/rewrite clipboard actions.
- Adds a manual GitHub update check and keeps the immediate Stop and in-place streaming fixes.
- Documents Windows-specific limits: scanned PDF/image OCR and screen capture are not included; `.docx` export is text-based.

# Caelvyr for Windows Version 1.1.0 (2026-11-05)

- Adds a self-contained Windows release package built for download.
- Makes Stop release the UI immediately while a cancelled connection finishes winding down.
- Updates streamed responses in place, preserving scroll position and avoiding full conversation redraws.
- Adds cancellation, UTF-8 streaming and incremental-rendering tests.

# Caelvyr Version 1.4.6 (2026-11-05)

- Formats completed answers with readable headings, lists, quotes and code blocks while keeping live streaming responsive.
- Adds hover-to-copy controls to individual code blocks.
- Adds local chat-history search across conversation titles and messages, with rename and confirmed delete actions.

# Caelvyr Version 1.4.5 (2026-11-05)

- Lets you add up to five context items total—images, PDFs, Word documents or screen captures—review each extracted text preview locally, and remove individual items before sending.
- Formats new Word exports with headings, bulleted and numbered lists, bold, italics and code blocks; original Word layouts, tables and images are not preserved.
- Follows the Mac’s light or dark appearance.
- Hides reply actions until you hover over a completed answer, while keeping Copy available as an accessibility action.

# Caelvyr Version 1.4.2 (2026-11-05)

- Shows a clear thinking or writing indicator while NOVA streams a response, with a labeled Stop button.
- Adds Copy to completed replies and Try again to the latest reply.
- Regenerates the latest reply in the same mode and with its original document context when applicable.

# Caelvyr Version 1.4.1 (2026-11-05)

- Adds **Word Doc** mode to create a document from a request or fill an attached Word document.
- Reads `.docx` and `.doc` files as text on the Mac, with a preview before sending their contents to NOVA.
- Lets you review and edit completed drafts, then save them as `.docx` files using the macOS save dialog.
- Uses the current request with each newly attached Word document so earlier drafts do not get mixed in.
- Exports text rather than the original document's formatting, tables or images; documents above the context limit cannot be filled in this mode.

# Caelvyr Version 1.4.0 (2026-11-05)

- Adds a context menu for importing images and PDFs, capturing a screen or window on macOS 14+, and adding copied text.
- Extracts readable text from images, PDFs and captures locally with Apple Vision; review it before sending it with a question.
- Keeps the original image or PDF on the Mac. NOVA V8 receives only the approved extracted text, with a 15,000-character limit.
- Adds PDF page limits and import size limits to keep context capture responsive.
- Keeps the newest response in view as its streamed text arrives.

# Caelvyr Version 1.3.5 (2026-11-05)

- Shows the installed version when NOVA is up to date and both installed and available versions when an update is found.
- Adds a compact **What’s New** view with release notes from the signed Sparkle feed before installing an update.

# Caelvyr Version 1.3.4 (2026-11-05)

- Remembers the selected rewrite tone and adds a dismissible first-run tip.
- Adds Preferences for Launch at Login, automatic update checks, check frequency, and the keyboard shortcut.
- Shows manual update check results in the panel and makes failed connection requests retryable.

# Caelvyr Version 1.3.3

- Adds one-click clipboard actions to summarize or rewrite copied text.
- Keeps quick actions explicit: text is read from the clipboard only when an action is selected, and NOVA starts a separate chat when needed.
- Adds a panel-header button for checking Sparkle updates immediately.

# Caelvyr Version 1.3.2

- Fixes launch failure by embedding the correct Frameworks runtime search path for Sparkle.
- Disables Hardened Runtime library validation so the app can load the embedded ad-hoc-signed Sparkle framework when distributed without an Apple Developer ID.
- Increments the marketing version to 1.3.2 and build number to 6.
- Users on 1.2.0, 1.3.0, or 1.3.1 must install this release manually once; later updates can install through Sparkle.

# Caelvyr Version 1.3.1

- Fixes launch failure by adding the app’s embedded `Frameworks` directory to the runtime library search paths, so macOS can load Sparkle.
- Increments the marketing version to 1.3.1 and build number to 5.
- Users on 1.2.0 or the broken 1.3.0 build must install this release manually once; later updates can install through Sparkle.

# Caelvyr Version 1.3.0

- Checks the signed GitHub-hosted Sparkle appcast once per day and includes a manual **Check for Updates…** menu item.
- Prompts before downloading and installing an update; verifies the signed feed and update archive before installation.
- Supports sandboxed installation through Sparkle’s installer service.
- Sets the marketing version to 1.3.0 and build number to 4.
- Existing 1.2.0 installs must install 1.3.0 manually once to receive future in-app updates.

# Caelvyr Version 1.2.0

- Keeps a labeled NOVA control in the macOS menu bar alongside the global shortcut.
- Adds a right-edge handle that opens the assistant with a spring-slide animation and returns it to the edge when dismissed.
- Starts with the assistant tucked away, ready to open from the menu bar, screen edge, Dock, or keyboard shortcut.
- Sets the marketing version to 1.2.0 and build number to 3.

# Caelvyr Version 1.1.2

- Runs as a regular macOS app with a Dock icon while retaining the menu-bar sparkle and global shortcut.
- Adds a standard app menu and a Dock-click reopen action for the floating panel.
- Uses the macOS template sparkle glyph for reliable light/dark menu-bar contrast.
- Enables the hardened runtime for Release builds to prepare for Apple notarization.
- Documents the Developer ID signing and notarization steps required for a no-warning shareable build.
- Sets the marketing version to 1.1.2 and build number to 2.

# Caelvyr Version 1.1.1

- Based on Version 1.1.0 and retains the original AppKit `NSApplication` / `AppDelegate` startup architecture.
- Adds an explicit, standard Xcode `BuildableProductRunnable` to the shared scheme's `LaunchAction`, pointing to the existing `Caelvyr.app` target (blueprint ID `E10000000000000000000001`).
- Keeps the original product name, bundle identifier, executable naming, entitlements, target membership, source files, and assets.
- Retains the `NovaChatModel` initializer correction, Carbon buffer-size type correction, immutable hot-key ID, and removal of redundant `await` expressions.
- Sets the marketing version to 1.1.1.

Validation performed: project/scheme structure and references, property-list entitlements, asset JSON and referenced image files, Swift syntax parsing, and ZIP integrity. A native macOS Xcode build and launch cannot be executed in this environment and must still be verified on macOS.
