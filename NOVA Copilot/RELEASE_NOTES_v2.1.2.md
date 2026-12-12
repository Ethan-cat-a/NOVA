# NOVA Copilot for macOS 2.1.2

## More reliable model replies

- Detects an empty or failed model stream instead of treating it as a successful blank reply.
- Tries the backup NOVA V8 gateway when the first gateway returns no reply text.
- Upstream OpenRouter stream errors are returned as readable errors, including failures sent after an HTTP 200 response.
- Refreshes owner access at launch and discovers the model name served by the local GPU.
- Lets the local GPU launcher select a fine-tuned model file and model alias with environment variables.

## Version

- macOS marketing version: **2.1.2**
- Build number: **48**
- Supports macOS 13 or later.
- Ad-hoc signed and not notarized; macOS may ask you to approve the app the first time you open it.
