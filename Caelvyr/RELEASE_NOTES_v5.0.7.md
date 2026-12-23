# Caelvyr 5.0.7 for Mac by Cometbound — Clearer checklists and more reliable Agent replies

- **Planning.** Short checklists can take a faster route once their items appear. Calculations keep reasoning enabled. With the matching gateway update, Agent can retry once if a short plan receives only a connection or keepalives for 10 seconds.
- **Checklist wording.** Agent keeps phrases like “room and board” together in comma-separated lists. If you correct or exclude an item, Agent can wait for the full answer before displaying a plan.
- **Numbered lines.** Requests for changing values, such as different fruits or the square of each line number, go to the model. Simple fixed labels with accents or emoji can still repeat locally.
- **Homepage searches.** Agent recognizes language pages with or without a trailing slash. A redirect path like /go/ no longer counts as a language, and a guide alone on another domain no longer hides a matching homepage.
- **Public GitHub files.** With the matching gateway update, you can ask for a file by path, repository and revision in ordinary language. Agent can quote a single top-level heading directly or show a labeled excerpt during a temporary model outage.

Cloud response times depend on provider load. The 10-second retry applies only before the provider starts work on the reply.
