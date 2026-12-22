# Caelvyr 5.0.5 for Mac by Cometbound — More reliable Agent replies

- **Homepage searches.** For a direct request for a project homepage, Cloud Agent can check the returned links on your Mac. It shows a possible match or tells you when it can’t identify one. A documentation page no longer stands in for a missing homepage on these searches.
- **Checklists.** Shorter instructions help Agent keep the checklist separate from the answer. The matching gateway update requests less reasoning for short, standalone plans and keeps full reasoning for longer conversations.
- **Python repairs.** The gateway can try a quicker answer for simple one-line sums and counts that skip an endpoint. It checks the function signature, operation and input range before accepting the quick fix. Generated code is never executed.
- **Calculator results.** When you explicitly ask for the integer results of several calculator calls in order, the gateway can return them directly.
- **Connection recovery.** If the provider sends no response headers within 15 seconds, the gateway can use its one retry for that turn. Completed tools stay in the conversation.

Cloud changes require the matching gateway deployment. Response times still vary with provider load.
