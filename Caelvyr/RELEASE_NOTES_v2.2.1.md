# Caelvyr for macOS 2.2.1

## Original API routing restored

- Uses the original NOVA V8 API endpoint first, with the Caelvyr gateway retained as a backup.
- Tries the backup before showing a reply when the first route cannot connect, returns a missing-route response, or returns a server error. It does not retry account, request or rate-limit errors, and never repeats a reply after text has appeared.
- Makes a failed request visibly red in the header. Click the status to read the API's detailed error.

## A cleaner Caelvyr panel

- Removes the extra AI and Core labels so the app title is simply **Caelvyr** on one line.
- Replaces the segmented mode strip with a compact dropdown: **Caelvyr Rapid**, **Caelvyr Precision** and **Caelvyr Agent**.
- Keeps the existing mode identifiers sent to the API, so saved chats and gateway model routing remain compatible.

## Version

- macOS marketing version: **2.2.1**
- Build number: **52**
- Universal app for Apple silicon and Intel Macs running macOS 13 or later.
- The app is ad-hoc signed and not notarized; macOS may ask you to approve it the first time you open it.
