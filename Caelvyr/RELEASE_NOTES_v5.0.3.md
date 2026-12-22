# Caelvyr 5.0.3 for Mac by Cometbound — Agent reply fixes

- **Code repairs** get a second check when a one-line Python fix repeats the original expression or drops the function header. Caelvyr checks the text without running your code.
- **Dollar totals** keep the dollar sign when you ask for only a dollar amount, even if the model returns a bare number.
- **Short replies** skip unnecessary tool instructions for supported requests. End a simple text prompt with “No tools.” to keep it in the conversation.
- **GitHub and cloud requests** can recover from more temporary service errors without repeating completed Agent actions.
- **Checklists** appear in the Plan view when a model sends the steps as a flat list of pairs.
