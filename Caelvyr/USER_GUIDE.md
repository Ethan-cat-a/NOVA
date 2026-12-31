# Caelvyr for macOS — User Guide

**Caelvyr 5.2.0 by Cometbound · macOS 13 or later**
This guide is reviewed and updated with each Caelvyr release. Open it in the app from **Help → Caelvyr Quick Start Guide**.

## Start Caelvyr

Pull the violet handle from the right edge of the screen to open the drawer. Click the violet **New chat** button in the workspace sidebar to start a conversation. The current mode and selected chat have a lavender background. Send, Ask and Steer turn violet when ready. During a reply, the avatar’s eyes glow violet and the Agent activity dot pulses. To keep these highlights steady, enable **System Settings → Accessibility → Display → Reduce motion**.

- Click the Caelvyr logo in the menu bar to open the drawer. Look for the comet with two eyes and a star. **⌘⇧Space** requests the current tab in Vaeltrio 2.0 and toggles the drawer in other apps.
- Press **⌘K** in Vaeltrio and type **Caelvyr** to open the answer bubble, prepare a study guide or review a project patch. You can edit the excerpt before sharing it.
- Click **Find an action** at the bottom of the sidebar or press **⌘K** to find tools, chats, modes and attachments.
- Use **Window → Open Caelvyr Window** for the full resizable window. The header or **Window** menu returns to the side drawer.

Use the mode picker under the chat title to choose Rapid, Precision or Agent. In the rounded message field, use the books button for document folders and memory, or the paperclip for attachments. Press **⌘Return** to send.

## Personalization

Open **Preferences → General → Personalization → Customize**. Each signed-in account has its own style and profile choices in each Space on this Mac.

- With **Plus** or **Pro**, choose Midnight, Sakura, Ocean or Lavender for chat accents and the conversation background. Pro also includes Prismatic. Reduce Motion keeps the gradients still. Usage bars turn orange near a limit.
- Right-click a chat or choose **… → Customize chat** for an icon, folder or background. Type a new folder name or choose an existing one. Use the folder menu above recent chats to filter, and choose **All chats** to clear it. No files move on disk.
- Under **Personalities**, create a named style, then select it. Change it from the chat mode menu or select **Default** to turn it off. The instructions go to the provider you reviewed with ordinary text chats. Check the destination again after changing provider settings. Never put secrets in a profile.
- Your saved choices and notes remain on this Mac when access expires. Premium options pause until you restore the plan. With a direct provider, open Personalization to check your saved account. Chat still goes to the direct provider.

## Photos and videos

1. Open the paperclip and choose **Analyze photo or video…** or **Paste image for analysis**. You can also drag one file into chat or press **⌘K** and search for “video”. Choose a photo up to 50 MB or an MP4 or MOV up to one hour long.
2. Check the thumbnails and destination below the message field. Hover over a thumbnail for the sample times. Click **×** to remove the preview. For text extraction alone, choose **Extract text from image or document…** instead.
3. Choose **Inspect on Mac** for a private preview. Apple Vision looks for text and possible subjects. Each frame also shows an average color. Results can be imperfect. Close the preview and remove the attachment to finish without sharing it.
4. For a quick local reply, type **What objects can you see?**, **Read the text** or **What is the average color of each frame?** Check that the preview says **On this Mac · No upload** before sending. Caelvyr saves the reply in this chat and excludes the local exchange from later model requests. These English shortcuts work without a model or cloud credits.
5. With Caelvyr Cloud selected, try “List the captions in each frame in order” or “What is the dominant color of each image?” The gateway can read clear English text, numbers and dominant colors directly. **Cloud extract** identifies these plain-text results. They stay in this chat and are excluded from future model requests. If any sample is unclear, a free vision model can receive the question and all the samples.
6. Ask a question such as “What changed between these frames?” or leave the question blank for a summary. Send when ready. For a short event, trim the clip around it first. Caelvyr checks up to 12 small previews on your Mac and replaces similar samples when it finds a different scene. The final selection has up to four moments. It can miss fast motion and cannot hear sound.

When the preview names a provider, Caelvyr sends it the question and resized JPEGs. If the provider times out or is unavailable before answering, Caelvyr can show **Local observations only**. These are visual clues from the Mac. The provider may have already received the request.

The original file, audio, filename and other conversation context stay out of this request. Desktop tools are disabled for this turn. Cloud account limits still apply. Caelvyr Cloud uses free vision models and can send an ordered sheet of frames on a retry. Your own provider may charge for requests. For direct providers, choose a model that accepts images, including multiple images for video. For local inference select a compatible Ollama model and check that the destination says **Local · Ollama**.

Chat history retains your question, a media label and the reply. Reattach the file to inspect it again or retry. Send documents, Git summaries and Word export requests separately.

## Orbit

Drop a file onto the violet handle or press **⌘K** and type **Orbit**. Click **Add files** to use Finder or **Paste** to add copied text or an image. The floating panel closes with **Esc**. Closing it keeps your draft during this session and lets running tasks continue.

### Compare sources or draft a reply

1. Combine up to eight items. Click a filename to search the preview. A preview may contain an excerpt of up to 6,000 characters per item, taken from up to the first 12 PDF pages. Screenshots use on-device text recognition. Check the text for mistakes. Searching a preview leaves the full preview in the request.
2. Enter a question or use the suggested prompt. For an email, use a plain-text .eml file or paste the subject and body. Check for private headers and remove any sensitive sources. After drafting, **Follow up** opens a separate reminder for review. Caelvyr does not send the email.
3. Check the destination and click **Run in background**. The prompt, source names, preview text and enabled workspace instructions go to the selected provider. **Auto** chooses Rapid for short requests and Precision for longer requests, comparisons and code. Choose **Agent** to enable tool requests. Orbit asks before running desktop tools and does not inherit chat pointer control.

### Pro workflows

Open **Orbit** with ⌘K, then click the **Auto** or mode menu beside **Run in background**.

- **Batch documents** runs one Precision request per item, with the same prompt and your workspace instructions. Add two to eight documents and review the text excerpts. Each result appears separately in Tasks. If the queue is too full, nothing starts. Each task can use credits.
- **Deep Research** accepts a short public topic without attachments. Review the question before it goes to Vaeltrio Search, Crossref and English Wikipedia. The question and up to seven public excerpts including available research abstracts go to Precision. Workspace notes and instructions stay out of this workflow. Check the numbered references under **Public excerpts**. The app checks reference numbers. Verify important claims against the linked sources. If the draft lacks two usable references it shows excerpts instead. Search requires internet access even with Ollama.
- **Custom Agents** are created in **Preferences → Personalization**. Name the Agent, describe its task and select the tools it can request. A tool remains blocked until you approve the specific call in Tasks. The Agent cannot control the pointer. Select the saved name in Orbit’s mode menu before submitting. Review or edit the profile after changing providers. Paused tasks retain their original profile and require it to resume.
- Owners can enable **Early access** in Personalization, then choose **Compare Rapid and Precision** in Orbit. Both models receive the same inputs in separate requests. Open each result in Tasks.

### Tasks and privacy

**Option-click** the menu bar icon for **Tasks**. A count appears while work is active. An exclamation mark indicates a pending approval. Check the tool, inputs and destination before choosing **Allow once** or **Deny**. Up to two tasks can work at once on Free and Plus, or four on Pro and Owner, with up to eight queued or active. You can keep using normal chat.

Choose **Pause** to stop a request. A resumed reply sends its original request and the end of the partial answer back to the original provider and model configuration. This uses a new request and may cost credits. Review tool activity first. A paused task cannot reverse actions already taken. After relaunch, interrupted requests wait for you to resume. Use **Scan again** to reselect a folder after a restart.

Each workspace stores up to 24 tasks locally, including submitted prompts, excerpts, results and folder paths. Use the trash button on a finished or paused task to remove it. **Privacy** shows up to 80 recent Orbit and chat events including attempted destinations. It is a local activity log with no prompt or response bodies. Clearing it leaves task files and chat history intact. Other features such as the selection bubble have their own sharing controls.

### Spaces

Existing data stays in **Personal**. Use **Spaces** to create or switch projects. Finish any chat, clear drafts, pause Orbit jobs and finish any pending undo first. Chats, memory, instructions, document folder choices, routines, Orbit tasks, schedules and activity logs are separate. The underlying files remain where you put them. Account, provider, clipboard and app settings are shared. Workspaces organize your work within one Mac account.

Save optional instructions for the displayed provider. They are included in chat and Orbit requests to that configuration. To remove them, clear the field and save. Memory notes still use the separate chat Memory controls.

### Local folder schedules

Drop a folder for a one-time organization preview. In **Schedules**, type “Every Friday at 9 am, organize Downloads and summarize this week’s documents.” You can request either action separately. Use daily, weekdays, weekends or named days. The default time is 09:00 local time. Select the actual folder, check the interpreted actions and time, then choose **Allow and schedule**. Pause, run or remove a saved schedule from the same panel.

Schedules run in the active space while Caelvyr is open. Missed runs catch up once. A full queue or expired folder permission can pause a schedule. Check **Tasks** for results. Highlights select sentences locally from up to eight recently modified PDF, DOCX, RTF, Markdown or text files in the last seven days. No scheduled content goes to an AI provider.

Review up to 100 top-level file moves by type. Nothing moves until you confirm. **Undo** restores unchanged files to free original paths during this session. **Keep moves**, deleting the task or quitting ends undo. Created folders remain. A fresh scan is required for a new set of moves.

## Quick Capture

Highlight a message and press **⌃⇧Space → … → Quick Capture**. You can also open **Quick tools → Quick Capture**, find it with **⌘K**, or choose the calendar button after previewing text in **Smart Clipboard**. To dictate a draft, press **⌃⇧M**, say “Remind me to call Sam tomorrow at 3 pm” and choose **Review**.

1. Choose **Reminder** or **Event**. The first line becomes the title and the remaining lines become notes. Edit both before adding. Titles can have up to 240 characters and notes up to 10,000.
2. Check the suggested date and time. Use **Detect date** after changing the text. If several dates appear or the suggestion looks wrong, set the time yourself. Date recognition depends on your Mac’s language and region. For an undated task, turn **Remind me** off. Scheduled reminders include an alert. Events start with a one-hour duration unless a time range is detected.
3. Click **Choose list…** or **Choose calendar…**. Allow access if prompted, then select a writable destination. Check the account and who can see it. Use the refresh arrow if the list changes.
4. Click **Add reminder** or **Add event** once. A confirmation shows where it was saved. Escape closes an unfinished draft without saving it. Only one draft can be open at a time.

Quick Capture uses macOS date recognition and no AI credits. It requests Calendar or Reminders access to list destinations and create the item you approve. Your chosen account may sync the item across devices or share it with other people. Dictation follows the Voice Commands speech settings.

## Smart Clipboard

Open **Quick tools → Smart Clipboard** or press **⌘K** in Caelvyr and search for **Smart Clipboard**. Click the sliders button to enable **Smart Paste · ⌘⇧V**. This takes over the shortcut from other apps while Caelvyr runs. Turn it off to restore their shortcuts. If the shortcut is busy, you can still open the panel from Quick tools.

1. Copy some text and open the panel. Click the circular arrow to refresh. Search by text or by type, such as **Link**, **Email**, **Code**, **Error** or **Address**. Choose a row to see the full text.
2. Try **Remove tracking** on a link with tracking parameters, **Domain only** on an email address or **Error line** on a log. Click **Original** to undo the preview. These suggestions work locally without AI credits.
3. Click the pin to keep a snippet in this Mac’s Keychain. Click the filled pin to remove it. To join snippets, choose **Combine**, select them in order and check the numbered rows. Click a row again to deselect it. Clips are separated by a blank line. Individual clips and combined text are limited to 100 KB.
4. **Copy** puts plain text on your clipboard and closes the panel. To paste directly, place the cursor in a supported app without selecting text, choose **Insert…**, check the destination and confirm with **Insert**. **Undo insert** works while the original cursor and text can still be verified. This uses existing Accessibility permission and supports up to 30,000 UTF-16 units. If unavailable, use **Copy** and paste yourself. Escape closes the panel.

### Clipboard privacy

**Keep recent clips** starts off. With history off, Smart Clipboard reads the current item when you open it or refresh. With history on, Caelvyr checks for changes while running and holds the last 50 distinct text clips in memory for up to 24 hours or until you quit. Rapid copies between checks may be missed. If automatic history is paused, use Refresh or allow pasting for Caelvyr in macOS System Settings and copy again.

Caelvyr skips marked private and transient items, secure input and some likely secrets. Detection is imperfect. Turn off history before copying secrets. **Clear history** or switching history off forgets recent clips. Pins remain until you remove them or choose **Clear pins…**. Neither action erases the system clipboard. Smart Clipboard does not send clips to an AI provider.

## Routines

Press **⌘K** in Caelvyr and search for **Routines**, or open **Quick tools → Routines**. Try **Meeting prep** to see the steps before opening any apps.

1. Choose **New routine** or use **… → Edit** on a starter. Give it a unique name and use **Add action** to add up to ten steps. The arrows change their order.
2. Use **Save & review**. Check the destinations and select **Run routine**. You can also search for the name in **⌘K** or press **⌃⇧M** and say **Run meeting prep**. Confirm the recognized command.
3. **Stop** prevents further steps. Apps already opened stay open and completed moves remain in place. If an action fails, edit the routine before retrying. Use **… → Delete** to remove a saved routine.

### Five ways to start

| Starter | How to use it |
| --- | --- |
| Start coding | Opens Visual Studio Code and GitHub, then asks for a folder. Edit the app name to match your editor. Use **Choose…** to remember a project folder. |
| Meeting prep | Opens Calendar, Notes and FaceTime. Replace FaceTime with your meeting app. It does not join a call. |
| Focus mode | In Apple Shortcuts, create a shortcut named **Caelvyr Focus** with the **Set Focus** action. Choose your preferred Focus and duration. Check the shortcut before running the routine. Caelvyr opens Notes and asks Shortcuts to run the named shortcut. Verify the result in Control Center. |
| Clean downloads | Choose Downloads or another regular folder. Preview up to 100 moves into Images, Documents, Media and Archives. Confirm with **Move**. Hidden items, subfolders, links, apps and unsupported types stay put. Changed files and existing destinations are skipped. Sort files must be the final action. |
| Morning briefing | Allow Calendar and Reminders access when prompted. The local agenda shows up to 12 ongoing or upcoming events and 12 unfinished reminders due today. If one permission is unavailable, the other list can still appear. Morning briefing only reads entries. |

**Approval and privacy.** Caelvyr stores routines on this Mac. You can skip the review screen for explicitly launched routines containing only installed apps, saved folders and HTTPS homepages. Editing the routine clears this choice. To turn review back on, use **… → Review every time**. Folder selection, URL paths, Shortcuts, file sorting and briefings always require review. Routines use no Caelvyr credits. Websites, launched apps and Apple shortcuts may use their own network services.

## Voice Commands

Press **Control–Shift–M** to open the floating bubble. You can also find **Voice Commands** in **⌘K** or **Quick tools**. The microphone starts off. Type a command, choose an example or tap the mic to dictate a new command. To stop recording, tap the stop button or press **Control–Shift–M** again. Check the transcript, edit any mistakes and click the action button. Escape closes the bubble.

| Try saying | What happens when you confirm |
| --- | --- |
| “Remind me to call Sam tomorrow at 3 pm” or “Create event team lunch Friday at noon” | Review a Quick Capture draft before choosing a destination and adding it. |
| “Open Notes” or “Launch Chrome” | Open an installed app on this Mac. |
| “Go to github dot com” | Open the displayed HTTPS website in your default browser. Use a domain without a path or query. |
| “Ask Screen” | Choose a window, display or screenshot and review the region before asking. |
| “How do rainbows form?” or “Ask why ice floats” | Send the question to the displayed provider in Rapid and see the answer in a bubble. |
| “Write a message to the team about Friday” | Review the notes in Quick Reply, choose a tone and decide whether to draft. |
| “Summarize this”, “Explain this”, “Rewrite this”, “Fix grammar”, “Make this shorter” or “Reply to this” | Review selected text from the original app. Edit it before sending it to your provider or opening Quick Reply. |

**Using a selection.** Highlight the passage first and press **⌃⇧M** while that app is in front. Select **Review text** to read the selection. If Accessibility is unavailable or the original app changed, paste the text yourself. Caelvyr never automatically uses the clipboard for these commands.

**Privacy and limits.** Commands use English phrases. You can type without granting microphone or speech recognition access. Apple Speech uses on-device recognition when available and may otherwise process audio online. Recording stops after 55 seconds. Caelvyr matches commands locally and checks for your confirmation. App and website commands use no model requests. AI questions and drafts can use credits or incur provider charges. The bubble has no Agent tools and cannot execute shell commands or send messages for you.

## Ask Screen

1. Press **Control–Shift–S** anywhere. If another app uses that shortcut, open **Quick tools → Ask Screen** or search for **Ask Screen** in Caelvyr with **⌘K**.
2. On macOS 14 or later, pick one window or display. Caelvyr takes one snapshot. On macOS 13, select a saved screenshot. Drag over the area you need and click **Use region**.
3. Review the text recognized on your Mac. Remove private details, fix mistakes or type missing details. **Copy text** works locally. **Retake** starts over.
4. Check the destination below **Ask Screen**. Only your question and reviewed text go to the provider by default. **Include crop** sends the selected region to Cloud Vision as a resized JPEG up to 800 KB or to a compatible direct vision model as an image up to 4 MiB. **Editing text does not redact the image.**
5. Choose **Read chart**, **Fix error** or **Explain**, or type a question. **…** includes **Summarize**. Suggestions change with the reviewed text. Press Return or click **Ask** to see the answer in a bubble.
6. For help with an app, select **Agent** before pressing **⌃⇧S**. Choose the app window, review the crop and choose **Guide me**. Describe your goal. Caelvyr can explain the controls in that snapshot. It has no tools in this bubble. Retake to show a change.

If Cloud Vision is unavailable before the first reply, the bubble may show local labels. That result stays out of chat and follow-ups. The cloud may already have received the crop.

Each follow-up, retry or continuation includes the reviewed material, including the crop if enabled. Requests may use credits or incur provider charges. Close the bubble to discard the capture. **Save to chat** stores the text conversation on your Mac and omits the image. The answer may still describe what was visible.

## Quick Reply

Try the offline example on the welcome screen or press **⌘K** in Caelvyr and search for **Try Quick Reply**. Pick different tones to see sample responses. The demo uses no credits and reads no messages.

### Draft a reply or write from scratch

1. Highlight an incoming message in another app. Press **⌃⇧Space** and choose **Reply** on the bar or under **…**. If you prefer to copy the message, use **Ask Caelvyr** and choose **Reply**. To start with your own notes, use **Quick tools → Write a message**, search for **Write a message** in **⌘K**, or press **⌃⇧Space** with no selection and choose **Write**.
2. Review the incoming text. Choose **Friendly**, **Professional**, **Decline** or **Custom**. Add details such as “Ask if 3 pm works.” Custom requires instructions. When writing from scratch, include your rough notes. Notes accept up to 2,000 characters.
3. Check the provider under the title. **Draft reply** or **Draft message** uses Rapid and sends the displayed incoming text, your notes, the chosen tone and any examples you explicitly included. Each request can use credits or incur provider charges. The bubble uses no Agent tools or chat memory. **Stop** cancels a running draft.
4. Edit the result directly. **Back** lets you change the instructions or tone. **Resume draft** restores your last reviewed version in this bubble. **Copy** puts the draft on your clipboard. Closing the bubble discards unsaved drafts.

### Use your writing style

Choose **Add writing examples** and enter a few short messages you wrote, up to 1,600 characters in total. Leave out names, secrets and confidential information. **Save** keeps the text in local app preferences. Choose **Use my style** to include the actual examples with the next draft request. It switches off after each request. The model uses examples as writing guidance. Always check the result for unintended personal details. Use **Edit examples → Clear → Remove** to delete the local copy. Deleting it cannot recall a request already sent.

### Insert without sending

1. Keep the bubble open. Click where you want to type in a supported app, leaving no text selected. Click **Choose field** in the bubble.
2. Check the app name, then click **Insert** within two minutes. Caelvyr checks the original app, window, field and cursor again before inserting plain text. It never presses Return or Send.
3. If needed, choose **Undo insert** while the inserted text or ending cursor is unchanged and the same field is active. Undo expires after two minutes. Check the destination before trying again if the app doesn’t confirm the edit.

Insertion requires existing Accessibility access. Secure fields, password managers, Terminal and some custom editors are unsupported. **Copy** and paste manually if the destination cannot be verified.

## Quick tools

Open **Quick tools** in the sidebar or press **⌘K** in Caelvyr. You can use the following tools without starting a chat.

- **Instant Rewrite** works in the source app. Highlight editable text, press **⌃⇧Space** and choose **Rewrite**. Use **Style** to request another version of the original from the same provider. Each style uses a new request. [Compare, replace or undo the edit](#replace-selected-text).
- **Open an app, website or file** by typing **open Safari**, **go to github.com** or **open file** in **⌘K**. Check the match, then press Return. Use a full path such as **open ~/Downloads/Plan.pdf** to open a supported document directly. For a bare filename or a path that needs permission, choose the document in the file picker. These commands run locally. Opening a website connects your browser to that site.
- **Format clipboard** reads copied text when you open the tool or click **Refresh**. Choose Clean text, Bullets, Checklist, Markdown table or Format JSON. For tables, copy tab-separated cells with headings in the first row. Edit the result, then choose **Copy result** to replace your clipboard with plain text. If the clipboard changed, refresh first. Formatting stays on this Mac and accepts up to 100 KB.
- **File actions** works with one file at a time. Change the filename or choose another folder, then click **Review changes**. Choose the current folder to grant access for a rename, or another folder to move the file. Check both paths before clicking **Apply**. The extension stays the same. Choose a new name if the destination exists.
- For a summary or export, click **Preview text for summary or export**. Check the extracted text and edit any recognition errors. The preview supports files up to 20 MB, the first 12 PDF pages and up to 15,000 characters. **Export** saves the displayed text locally in a new TXT, DOCX or PDF file. Images and the source layout are omitted. **Summarize** sends the reviewed text to the displayed provider using Rapid.
- **Saved tasks** keeps up to 20 reusable prompts in local preferences. Choose **New task** and enter a name and prompt or click **Use current draft**. Save, then search by task name in **⌘K** or choose **Insert**. Caelvyr adds the prompt after your existing draft and waits for you to send it. Use **…** on a task to edit or delete it. Tasks are separate from chat memory. Keep secrets out of saved prompts.

## Study

Press **⌘K** in Caelvyr, type **Study** and select it, or open it from the **…** menu. Your chat draft stays in place. Start with **General** or use **+** to create a subject.

### Learn from your own material

1. Enter a question or choose **Add file** to replace the input with a PDF, Word document, text file or image. Check the preview. For a PDF, enter up to 12 page numbers or ranges, such as **2, 8–11**, and click **Preview text**. Count from the first page of the file. Printed page numbers may differ. Study uses up to 15,000 characters. If a scanned page has no readable text, try adding an image of the page.
2. For a diagram or equation on macOS 14 or later, choose **Capture area**, pick one window or display, then drag over just the part you want. Choose **Use region**. On macOS 13, use **⇧⌘4** to save a screenshot and add it as a file instead.
3. Check symbols and correct the recognized text. In Study, Caelvyr Cloud uses text only, so describe shapes and arrows in words. With a compatible direct vision model you can select **Send this image too** for a preview up to 4 MB. The chosen image is included again with lesson follow-ups.
4. Choose **Tutor** for a guiding question. Answer in your own words or ask for a hint. **Show solution** requests the full answer. Choose **Explain** to start with a worked example instead.
5. To test your understanding, choose **Teach Me Back**. Explain the concept as if teaching a beginner. Caelvyr can point out a gap and ask for an example or a revision. Check feedback against your source. Each turn uses your selected provider.

If the model cites a page, click the **Page** button beneath the explanation to see the text Caelvyr extracted. A link confirms that the page was included. Check the passage yourself to confirm that it supports the answer. Editing the extracted text turns off page links.

To start from another app, select an equation and press **⌃⇧Space**. Choose **Formula** in Quick Actions or its **…** menu. To practice a passage, choose **… → Practice in Study**. Review the text and subject before starting.

### Practice and review

Choose **Practice** or **Practice this** after a lesson. Choose 3, 5 or 10 questions and click **Create exam**. You may get fewer if the material is short or some questions are unusable. Answer every question, then grade the exam. Caelvyr compares your answers locally with the model’s key. Check the explanations against your original material, especially before saving missed questions as cards.

Leave the timer on **Untimed** for regular practice. For a mock exam, pick 5, 10, 15 or 30 minutes and click **Create mock exam**. The clock starts when the questions appear. You can finish early by marking the exam. The deadline stays fixed if the Mac sleeps or you save and close. When time runs out, blank questions count as missed and appear in your Mistake Notebook. A saved exam that expires while closed is marked when you resume it.

**Review** shows your subject’s due cards and recent progress. Expand **Mastery map** and click **Practice** beside a topic to put its name in the input. Add any source material you want the exam to use. Existing flashcards stay in **⌘K → Flashcards → All cards**. Choose **… → Move to deck** beside a card to file it without changing its schedule.

- **Daily Review** appears when you have missed questions or due cards. It mixes up to five items in this subject and runs locally. Answer each question or reveal and rate a card. Each answer counts immediately, even if you close the review early.
- Expand **Mistake Notebook** to check the choice you made and the explanation. It stores up to 30 distinct misses per subject. Answer the same question correctly to clear it, or click **Remove** to hide it without changing your score.
- **Smart Retest** replaces the Practice input with up to five recent missed questions, correct answers and explanations. Edit this material and check the provider. **Create exam** asks for new problems about those concepts. A different question on the same topic leaves the original mistake in your notebook.

### Plan for an exam

- Choose **Review → Set exam date** and click **Save plan**. Click the countdown to see your next seven days or the remaining days through the exam, whichever is shorter. The suggested tasks adapt to your subject’s recent topics and missed questions. You start each activity yourself. **Clear date** removes the plan and keeps your progress.
- **Exam readiness** shows the percentage correct across up to 30 recent graded answers, including Daily Review questions and timed misses. It appears after five answers. Flashcard ratings and lesson feedback don’t affect it. Use it to choose what to practice. An actual exam may cover different material.
- The **Mastery map** lists topics from those same answers, weakest first. Topics with fewer than three attempts show **Keep testing**. After three attempts, below 60% shows **Revisit**, 60% to under 80% shows **Building**, and 80% or higher shows **Mastered**.
- A subject earns one streak day when you receive an explanation, get a reply to a lesson follow-up, rate a subject card or complete graded practice with at least one answer. Study again the next calendar day to keep it going. Streaks begin with activity in 4.2.0.

### Save a session

Close the Study window during a lesson or unfinished exam and choose **Save & Close**. This stops any pending request and saves one session on this Mac, replacing any previous save. It includes the reviewed material, any shared image and notes, completed exchanges, your draft or exam progress, and provider settings. Store sensitive material only if you want to keep a local copy.

Reopen Study with an empty Learn or Practice input. **Resume** reopens the session and removes the saved copy. Save again before quitting if you need another break. The trash button deletes the save. Resuming sends nothing. If you changed providers, restore the original settings before sending a follow-up.

### Subject memory and privacy

- Open the subject menu and choose **Edit subject and memory** to add goals or preferences. Use **Preview** and **Include subject memory** to share those notes for one lesson or exam. Study keeps regular chat memory, other subjects and Agent tools out of requests.
- Check the provider shown before starting. Study uses Precision for lessons and exams. It sends the subject name, current difficulty, reviewed material and any options you enabled. Follow-ups include the original material, the opening response and up to four recent exchanges. Model requests can use credits or incur provider fees. Grading and flashcard review work locally.
- Each subject starts at Standard. After three answers, the latest ten determine the next difficulty. Below 60% gives Foundations, 80% or higher gives Challenge and the rest stay at Standard.
- Subject names, notes, the Mistake Notebook and up to 200 recent topic results per subject stay on this Mac. Resetting scores clears the notebook and streak but keeps the exam date. Dates, streaks and readiness calculations stay on this Mac. Removing a subject deletes its saved session. Use **Edit subject and memory → Manage** to reset scores or remove a subject. Removing a subject keeps its cards in **All cards**. If multiple unfiled cards have the same question, each has a copy number. You can change either answer without renaming the question. Ending a lesson or discarding an exam clears unsaved progress.

## Choose what Caelvyr remembers

1. Open **Memory** in the workspace sidebar, the **…** menu or the **⌘K** command palette.
2. Write a short preference, such as “Keep replies concise and use British spelling.” Choose **Add**. You can keep up to 12 notes on Free, 50 on Plus or 200 on Pro and Owner, each up to 240 characters. If you change plans, only the first notes up to the current limit can be shared. For a project note, enter a name up to 48 characters below the note. Leave the field empty for a general preference. Edit any note in place, use its trash button to remove it or choose **Clear all**.
3. Check the notes you want to use, review the provider shown at the top, turn on **Use in chats** and click **Save**. Leaving the switch off saves your notes without sending them.

Memory starts off. Caelvyr stores notes in this Mac’s local app preferences and does not automatically learn from chats or files. Avoid passwords and other secrets. Enabling memory shares checked general notes with the selected provider on chat requests, including Agent and document requests. A project note is included only if the current message mentions its full name, ignoring capitalization. Attached files, Git summaries and older messages cannot trigger a match. Bubbles and photo or video analysis omit these notes. This can use extra tokens. Changing provider configuration requires enabling memory again.

The violet **Memory** count below the composer shows how many notes match your draft. Click it to open the editor. Press **⌘K** while drafting to bring a relevant action such as Ask Screen, Git status, writing or Memory near the top. Suggestions never run automatically. Click the pause icon beside it to skip one message. You can resume before sending. Removing a note stops it being added to future requests. It does not erase earlier replies or copies already sent to a provider.

Hover over a reply for **Shorten** and **Continue**. Both send a follow-up without running tools or replacing your draft. In Agent mode these actions use Rapid.

## Ask Caelvyr first

1. Copy a passage or question in any app.
2. Click the purple lightning button in the Caelvyr header, or use the large **Ask Caelvyr** button on the welcome screen. You can also find the action with **⌘K**.
3. Choose an action to open the streaming bubble without changing your current chat. **…** shows the remaining actions.

## Ask about a live selection

1. Highlight a passage. Press **⌃⇧Space** (Control–Shift–Space) to show Quick Actions near the pointer. A “Reading selection…” message appears while the source app responds. Press the same shortcut again to close the bar and discard any pending selection. The usual **⌘⇧Space** shortcut still opens the assistant.
2. Live selection uses existing Accessibility permission. If the shortcut is unavailable, choose **Services → Ask Caelvyr About Selection** in the source app’s menu bar, or copy the passage and click the purple lightning button. These paths do not require Accessibility.
3. Check the preview and provider. Caelvyr shows your pins and fills any free spots with local suggestions. Open **…** for more. Reply opens a draft setup first. Other model actions send the selection to the provider when chosen. Long passages are limited to the first 15,000 characters. For longer material use a document attachment.

### Customize Quick Actions

1. Open **Preferences → Quick Actions → Customize** or choose **… → Customize Quick Actions** on the selection bar.
2. Choose **New**. Start with a blank action or a template such as **Exam notes** or **Code review**. Give it a unique name and write your prompt. Caelvyr adds the selected text for you.
3. Set **Suggest for** to choose when Caelvyr can suggest this action. **Never** keeps it available through **…** or a pin. Choose **Done** to return to the editor.
4. Pick a favorite for any of the three positions or leave it on **Automatic**. Choose **Save**. You can edit or remove a prompt under **My actions**. Removing a prompt also removes its pin and shortcut.

**Optional shortcuts** are off by default. Beside a pinned action, choose **⌃⇧1** through **⌃⇧9** and save. With the bubble closed, press that shortcut in a supported app to send the live selection directly to the saved provider. Reply shortcuts open the tone chooser and wait for **Draft reply**. Live selection requires existing Accessibility access. Use **⌃⇧Space** to preview before sending instead. If your provider settings change, number shortcuts show the preview until you confirm the destination by saving Quick Actions again.

Caelvyr stores custom prompts on this Mac. Keep secrets out of prompts. Running a custom action shares its prompt and the selected text with the provider. Custom actions cannot run Agent tools or replace text in the source app. Use **Copy** or **Save to chat** to keep an answer.

### Make and review flashcards

1. In Quick Actions, choose **… → Make flashcards**. Caelvyr sends the selected text to the provider shown in the bubble. Generating cards uses the same provider limits as other Quick Actions.
2. Check the questions and answers against your source. Uncheck any you want to skip, then click **Save**. You can save up to five cards at once. Duplicate questions are skipped. Closing the bubble without saving discards the drafts.
3. In Caelvyr, press **⌘K** and choose **Flashcards**, or use **… → Flashcards** in the header. Try to recall each answer before choosing **Show answer**.
4. Rate your recall. **Again** brings the card back in 10 minutes. **Hard** shortens the interval to at least one day. **Good** and **Easy** increase the interval. Each button shows the next delay. When you finish, Caelvyr shows the next review time.
5. Choose **All cards** and open **…** beside a card to edit or delete it. Editing keeps the review date.

Saved questions, answers and review dates live on this Mac. Reviewing uses no network or AI credits. Caelvyr shows due cards when you open Flashcards and sends no reminders.

### Replace selected text

Use **⌃⇧Space** in a supported editable field. Choose **Grammar**, **Rewrite**, **Professional**, **Shorten** or **Translate**. Translate targets your preferred Mac language. Expand **Original** to compare. Click **Replace** only if you want to insert the result as plain text. Formatting may change.

Leave the same field and text selected. Replace expires after two minutes. To revert, click **Undo edit** before changing the selection, typing a follow-up or closing the bubble. Undo also expires after two minutes and depends on the source app supporting text selection. If an edit cannot be confirmed, check the original app before pasting. Use **Copy** for read-only text, Services, copied passages and Vaeltrio excerpts.

### Continue in the bubble

Choose **Explain simpler** for a shorter explanation and an everyday example. **Quiz me** asks for one question at a time. Type or dictate your attempt to get feedback. Both actions send a follow-up to your active provider.

**Save to chat** saves the selection, answers and follow-ups in a new local chat. If you have a draft or a reply in progress, find the saved conversation in history. Otherwise it opens immediately. Closing an unsaved bubble discards the conversation.

When the first answer finishes, type a follow-up in the bubble or tap its microphone to dictate one. On first use, allow microphone and speech-recognition access. Review the editable transcript and tap **Ask** to send it with the selected text to your chosen AI provider. Caelvyr uses on-device recognition when the current language supports it; otherwise Apple may process the audio online. Stop recording with the mic button; dictation also stops automatically after 55 seconds.

Opening Quick Actions does not send your selection. Quick Actions does not monitor your screen or clipboard. Smart Clipboard has a separate, optional history setting. If an app does not expose its selection to Services, copy the passage and use the purple lightning button in Caelvyr.

The **…** menu also has this action. **Summarize** and **Rewrite** remain available when you want to review a clipboard action before sending it.

## Choose a response mode

- **Caelvyr Rapid** gives quick, direct replies.
- **Caelvyr Precision** takes more care with complex questions.
- **Caelvyr Agent** is for coding, documents, and tools in the main chat.

Edits, summaries and [Quick Reply](#quick-reply) drafts use Rapid. Explain, Quiz me and Debug use Precision when selected and Rapid otherwise. The bubble uses your selection and recent follow-ups without chat memory or computer tools.

## Cloud plans and Alipay

Click **Plans & billing** in the window header or **Plans** in the side drawer or Account. You can also press **⌘K** and search for “billing”. Compare all three Caelvyr Cloud plans before signing in. Plus costs ¥1 for one calendar month, doubles both allowances and supports longer Rapid and Precision replies. Pro costs ¥10 for one calendar month, gives you ten times Free’s weekly allowance with no five-hour cap and adds longer Agent replies. Purchases do not renew automatically.

Sign in with a verified account. Choose **Get Plus with Alipay** or **Get Pro with Alipay** and scan the code. Check the merchant and amount before paying. Return to **Plans** and choose **Check payment** or **Refresh**. If you already paid, wait for confirmation before trying again. Choose **All plans** to return to the comparison, then open **History** for recent checkouts. Your Alipay order history contains the payment receipts. You can choose a new plan when your current one expires.

Owners keep unlimited usage. Brief anti-spam limits still apply. Direct providers and Ollama bypass Cloud allowances.

## Choose an AI provider

Open **Caelvyr → Preferences → AI Provider**. Caelvyr Cloud is the default. You can also set up OpenRouter, an OpenAI-compatible endpoint, or Ollama. **Local · Ollama** means the configured server address points to this Mac. A remote Ollama address or a custom OpenRouter server shows its hostname. Review that destination before sending sensitive material. For a direct provider, choose separate model IDs for **Rapid**, **Precision**, and **Agent**; Word Doc requests use Agent. Leave Precision or Agent blank to reuse the Rapid model. Existing shared model settings are carried into all three fields. Hosted providers may bill you for their API usage. Provider keys are stored in macOS Keychain, and direct requests go to the provider you configured.

## Use the computer pointer

1. Open a regular window in the app you want to use. In **Caelvyr Agent**, click **Safe** below the mode picker.
2. Choose **Unrestricted**. Leave **Pointer · Off** for chat and public web search without Accessibility. To control apps, choose **Pointer → All supported running apps** or a specific app, then **Enable for this chat**. Safe and Medium support one app at a time.
   - Caelvyr checks for existing access silently. If needed, click **Request Accessibility Access…** and review Caelvyr in **System Settings → Privacy & Security → Accessibility**. Return to the picker, click **Recheck** if needed, then **Apply** or **Enable for this chat**. Rechecking alone never enables control.
   - If macOS dismisses the picker, reopen it and select the app again. After an update, macOS can require approval again for this ad-hoc signed app. Keep one copy of Caelvyr in Applications and run it from there.
3. Try “Show the controls in Calculator, then point to the 7 key without pressing it.” The black-and-white Caelvyr pointer is separate from your mouse. A move highlights a target. A click presses an actual control through Accessibility. Scrolling works in areas with a vertical scrollbar.
4. Use **Stop** in the floating bar or the chat to cancel pending steps. Completed clicks cannot be undone by Stop. **Reset** in the access picker clears remembered tool approvals and disconnects the app.

| Level | What runs automatically |
| --- | --- |
| Safe | No automatic pointer steps. You can still remember a supported tool approval for the chat. |
| Medium | Calculations, attached-document searches, pointer movement and scrolling. Sharing controls and clicking require approval. |
| Unrestricted | Medium actions plus public GitHub reads, public web searches using terms from your search request, listing controls, selecting native tabs and pressing supported Calculator keys. With all apps selected, Agent can also bring a supported running app forward by name. Other clicks require approval. |

**Unrestricted stays on across replies in this chat.** Reset, Stop, clearing or switching chats, changing providers, leaving Agent or quitting restores Safe. You can keep asking follow-up questions without re-enabling access. Each new reply starts with fresh controls. Switching apps discards the previous app’s targets.

Try “Switch to Finder, then show me the controls in Calculator” with both apps running. Caelvyr resolves app names on your Mac. It does not send a list of every installed app to the model. If a name is ambiguous or the app is closed, open the app and use its exact name. Passwords, System Settings, Terminal and certain other sensitive apps are excluded from pointer control. The reviewed Terminal tools are still available.

Access applies to the available tools only. macOS stores the underlying Accessibility permission separately. You can revoke it in System Settings.

The selected model can receive up to 44 control labels at a time. Labels may include sensitive information. The pointer does not capture screenshots, extract text field values, type passwords or accept arbitrary screen coordinates. Some apps, custom canvases, games and web content may expose few or no controls. Open a standard window, dismiss any dialog yourself, and retry if the window changes. Pointer sessions allow up to eight tool calls per reply.

## Search the web

Select **Unrestricted** and try “Search the web for solar eclipse and cite the sources.” The paperclip menu also has **Agent tools and permissions → Search the web**. You can choose **Pointer → Off** to use web search without Accessibility. No browser tab or Vaeltrio installation is needed.

Queries go to Vaeltrio Search even if you use Ollama. Agent receives up to five titles, links and available snippets. Searches using terms from an explicit search prompt can run automatically. Review other queries before sending them. Keep sensitive details out of search prompts. Reading a specific open Chrome or Vaeltrio tab uses the separate approval flow below.

## Ask for a short Agent reply

For a self-contained, single-line question in Cloud Agent, end the prompt with “No tools.” to skip tool setup. For example, ask “Rewrite this sentence in plain English. No tools.” Earlier messages in the chat still provide context.

Cloud Agent can skip tool setup automatically for short requests like “Translate into Spanish: See you tomorrow” or “Alphabetize these names: Riley, Jamie, Sam”.

For an official website, try “Search the web for Python programming language. Give me the official project homepage.” Cloud Agent can check up to 20 returned URLs on your Mac for this type of request. Vaeltrio Search receives the query. If one matching HTTPS domain appears, Caelvyr shows a possible homepage. A match doesn’t verify ownership. If the results include both a guide and documentation on matching hosts, Agent may suggest a homepage marked **unverified**. The source link shows where that suggestion came from. Language landing pages can end in either /en-US or /en-US/. When several domains match, try a more specific project name.

With the matching gateway update, try “Read README.md from apple/swift-collections at ref main. Return only the exact heading.” If the file has a single top-level Markdown heading, Agent can return it directly.

To read a public GitHub file, try “Use github_public_read to read the public file README.md in apple/swift-collections at ref main. Summarize the introduction.” Start a fresh chat and include the file path, owner, repository and revision. With the matching gateway update, if the model can’t answer after a temporary outage, you may see a labeled excerpt. Treat it as untrusted file content.

To repeat exact text locally, start a new Cloud Agent chat without attachments or extra context. Try “Return exactly 10 numbered lines. Each line should have two digits then a space then Málaga 🪐, starting with 01 and ending with 10.” The local formatter supports up to 500 lines within its size limit. Use one fixed label, optionally with emoji. Multiword phrases and instructions to change each line go to the model, so they require a connection.

For totals, try “Add two more at the same price. Reply with only a dollar amount.” Caelvyr adds a missing dollar sign to a bare number. It never converts currencies.

For a short Python repair, paste a one-line function with its return statement, describe the bug and ask for the corrected function on one line. With the matching cloud update, Agent can restore a missing declaration for a simple function or request a revision when the expression is unchanged or the signature differs. For a simple sum or count that skips the first or last element, Agent can check a quick repair against the original operation and parameter. The check compares text. Test the answer with your own inputs before using it.

For raw calculator results, try “Use calculate twice. Multiply 6 by 7, then add 3. Return both integers in order.” The matching gateway update can return successful integer results directly. Ask for an explanation if you want the steps.

## Follow a plan and steer Agent

Try “Make a packing checklist. Include chargers, water and maps.” Cloud Agent can show two to six explicitly listed items before the answer arrives. These labels are for tracking progress and cannot run actions. Separate items with commas to keep phrases like “room and board” together. If you exclude or correct an item, Agent may wait to show the list. Simple lists can use a faster reply, while numeric tasks keep reasoning enabled.

For a plan that needs no outside information, try “Make a checklist for a workshop with 25 guests and a $200 budget.” Cloud Agent can produce the checklist and answer together. If you need it to use a tool, name the tool or source in your request.

Try “Calculate the cost of 12 tickets at $18 each, then compare that with a $200 budget.” In **Caelvyr Agent**, look for **Plan** above the input during a regular reply. Word drafts and project patch reviews keep their own controls.

- **Plan** opens a checklist and a timeline with the newest event first. Caelvyr builds a checklist from your request on your Mac. Compatible models can suggest more detailed steps in the same response. Checking a box records your own review. It never runs a tool or grants access.
- The timeline shows local tool requests, approval waits, results and reply status. Server-side plugin activity may be unavailable. A result means the tool returned information. Check the answer before treating the task as complete.
- To change direction, type “Use a $250 budget instead” and choose **Steer** or press **⌘Return**. Caelvyr stops the current reply, clears pending and remembered approvals, disconnects the pointer and starts a new reply in **Safe** mode. It keeps the partial answer and sends recent chat history and local tool status. Raw tool results and attachments are not automatically reattached. A new request can use additional credits or tokens.
- **Stop** cancels pending steps without submitting the draft. Actions already performed cannot be undone. Close any open system dialog before using the controls.
- Afterward, choose **Plan & activity** below the reply. The checklist and timeline last for this session. Retrying replaces them. The correction and partial reply remain in chat history.

## Let Agent use tools

In Caelvyr Cloud, try “List the files in a folder”, “Read the active Vaeltrio tab” or “Ask me to share text from Notes”. Agent can recognize a fresh request on your Mac before contacting the model. These shortcuts use the text you type in chat. Attachments, saved preferences and earlier replies cannot trigger a shortcut by themselves. Your existing permissions still apply.

When you decline, Agent stops that request. If an action cannot be verified, ask for that single action again. A simple Terminal listing can appear directly in chat after review. As with any chat message, later questions may include recent chat history.

Choose **Caelvyr Agent** and open the paperclip → **Agent tools and permissions**. Pick a prompt starter, finish your request and send it. For example, try “Search Vaeltrio for the history of the printing press” or “Show the largest files in a folder I choose.”

Review the action, provider and exact request in the chat. Choose **Allow once** or **Deny**. Dedicated browser, Terminal and app handoff tools require fresh approval. The pointer follows the access level above. For local calculations, attached-document search and public GitHub reads with direct providers, you can also allow that tool for the chat. To revoke these permissions, choose **Reset to Safe and disconnect** in the tools menu.

- **Vaeltrio** — Install [Vaeltrio 2.2.1](https://github.com/Ethan-cat-a/Nova-OS/releases/tag/v2.2.1) or later. Search in a new tab or ask about the active page or selection. Edit up to 6,000 characters in Vaeltrio before sharing. Private tabs and local pages are excluded. The two apps exchange text through temporary named macOS pasteboards. Use this on a trusted Mac.
- **Terminal** — Choose a folder for a read-only listing (`ls -1p .` or `ls -lhp .`), location (`pwd`) or disk space check (`df -h .`). Edit the output before sharing. For other commands, paste the output yourself. Caelvyr has no arbitrary shell access.
- **Other apps** — Choose an application to open, paste text for review or edit a draft before copying it. You paste and send the draft yourself. Remove passwords and personal information before sharing.
- **Chrome** — A direct model with tool support can request the active page or a Google search. Search replaces the current tab. Approval lets Caelvyr send the extracted text to your provider. macOS may ask you to allow Chrome automation. Page reading requires **View → Developer → Allow JavaScript from Apple Events** in Chrome.

Desktop actions work with Caelvyr Cloud and compatible direct models. Each follow-up can consume additional credits or tokens. Cloud plugins run separately on the server. Project changes require a reviewed diff and per-file approval.

After a tool request, expand **Tool activity** under Caelvyr’s reply to inspect the approved arguments and the exact untrusted-data block prepared for your provider. The log also shows whether the provider returned a follow-up response. It stays in memory for the current session and is not saved with chat history.

## Documents and study notes

- Use the paperclip to attach a PDF, Word document, image, or supported text file. Review extracted text before sending it.
- Enable **My Documents** only for a message when you want Caelvyr to search folders you selected.
- Use **Create study notes** to make an editable guide, then save it as `.docx` or `.pdf`.

## Continue an interrupted reply

If a Rapid or Precision reply breaks off, choose **Continue reply** in the alert. You can also hover over the latest interrupted reply and choose **Continue**. In an Ask Caelvyr bubble, choose **Continue** next to the partial answer.

Caelvyr keeps the text you have and asks the same provider to finish it. This is a new model request, so it can use credits and may repeat a few words. Check the join before using the answer. The request only runs when you choose it. In-place continuation is available during the current session while the provider settings stay the same. It excludes Agent runs, file generation, patches, flashcards and edits to the selection.

## Check speed and memory

Expand **Caelvyr → Preferences → General → Performance**. First reply text measures the time from starting the provider request until the first text reaches Caelvyr. First network byte and TLS timing describe the most recently completed chat network request, which can differ from the reply still streaming. **Reused connection** means that request reused an open connection. A dash means the measurement is unavailable.

Refresh **App memory** to sample the app’s current memory footprint. The panel uses local session measurements and does not send a test prompt.

## Updates and help

- Choose **Caelvyr → Check for Updates…** to check immediately. Caelvyr also checks automatically.
- The update prompt includes release information before you choose to install.
- Open this guide from **Help → Caelvyr Quick Start Guide** or the first-run tip. Version-specific changes are listed in the [release notes](https://github.com/Ethan-cat-a/NOVA/releases).

## Privacy and control

Caelvyr sends text when you choose an action or use a direct shortcut you enabled. Direct shortcuts use the live selection and never send clipboard contents automatically. The text goes to Caelvyr Cloud, your configured hosted provider, or your configured Ollama server. The answer bubble stays temporary unless you choose **Save to chat**. The bubble can copy its answer to your clipboard when you choose **Copy**.
