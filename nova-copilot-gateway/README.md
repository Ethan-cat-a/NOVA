# Caelvyr Gateway

Private server-side gateway for Caelvyr. It validates Supabase sessions, reserves weighted usage against rolling 5-hour and 7-day limits, routes each chat mode to an OpenRouter free model, and streams response text to compatible app clients as it arrives.

## Model routing

The gateway reads the active mode from the first conversation instruction sent by the app:

| Caelvyr mode | OpenRouter model | Settings |
| --- | --- | --- |
| Rapid (Fast) | `nvidia/nemotron-3.5-lightning:free` | Reasoning effort set to none for quick replies |
| Precision (Hard Thinker) | `nvidia/nemotron-3.5-super-vl:free` | Reasoning is enabled and excluded from the user-visible stream |
| CS Agent | `nvidia/nemotron-3.5-lightning:free` | Direct routing to NVIDIA with allowlisted tools and opt-in desktop context |

Rapid uses the free Super VL reasoning route for direct requests starting with “summarize”, “summarise”, “translate” or “give me a summary of”. These calls retain the Rapid usage category and have no tools. The streamed document filter restores ASCII hyphens in uppercase letter-and-number references only when the source supports a single spelling.

Set `CAELVYR_AGENT_PRIMARY=ultra` to opt into Ultra with high reasoning for Agent. These text routes allow one recovery attempt per turn on eligible NVIDIA errors before the current step returns content, tool data, reasoning or usage. A generic HTTP 400 can switch to free Lightning without reasoning options. A transient 502, 503 or 504 can also retry a Lightning step. Prior tool results, the tool budget and the original usage reservation stay intact. Rate limits, policy errors, context limits and authentication failures are excluded.

Mac 5.0.3 and later can send `agentReply` for a self-contained Agent turn. The gateway skips tool schemas for `plain`, `dollars` and `pythonRepair`. Plain and dollar replies use the single-response reservation. Dollar totals use the Precision reasoning model with Agent billing to account for changes across messages. A one-line Python repair uses the normal Agent budget. The gateway checks the short response before displaying it and can request one revision. Both completions count toward the same usage settlement. Generated code is never executed.

The 5.0.4 gateway requests a quick first pass on Lightning for simple one-line Python repairs. Indexing, slicing and tool selection keep normal reasoning. Subsequent steps use the normal model settings. If the provider rejects the quick option, the existing retry can drop it. The Python check compares the original signature and expression, ignoring superficial spacing outside quoted expressions. For exact Markdown headings, only a unique match in the GitHub tool output can restore nonbreaking or ordinary spaces. The `first_text` value in `Server-Timing` measures milliseconds from the start of authentication to the first response text ready to send.

An upstream 502, 503, 504 or empty stream can trigger one recovery attempt before the step produces content, reasoning, tool data or usage. Completed tool results stay in the conversation. The public GitHub reader can also repeat a failed GET once after a temporary 502, 503 or 504 when no Retry-After header is present.

Run these checks from the repository root.

    npm ci --prefix nova-copilot-gateway --ignore-scripts
    node --test tests/gateway/agent.test.js

The tests use real JPEGs and OCR. Authentication, token accounting and external model responses are simulated.

The first app instruction is converted to a `system` message for OpenRouter. Older app builds that omit a recognizable mode use Fast mode.

Rapid is weighted at 1×, Precision at 1.5×, and CS Agent at 2×. The gateway requests OpenRouter token usage for streamed completions and uses a bounded estimate only when a provider omits usage. Agent metering aggregates every model call and tool round in the turn.

## Photos and video frames

The Mac sends one to four resized JPEGs. Visual requests have no agent tools. A signed-in or guest session and one Rapid reservation are required.

* For narrowly phrased English text or dominant-color requests, a short-lived Node worker uses bundled Tesseract and JPEG decoding. Each request starts with fresh state. The worker receives no application environment variables and loads its English language file from the deployment. Identical frames share one read within the request, keeping each timestamp. OCR has four seconds for one frame and 1.25 additional seconds per distinct extra frame, capped at 7.75 seconds. All samples must pass the confidence checks. Direct results set the X-NOVA-Model header to “Caelvyr Cloud Extract” and settle with zero model tokens.
* General questions, uncertain results and unavailable workers use the free router, Nemotron 3.5 Super VL Free or Gemma 4 26B Free. A warm instance skips a route for 60 seconds after a retryable 502, 503 or 504 before any output. The instance retains only model IDs and deadlines. A transient failure before work starts or an explicit single-image restriction can trigger one retry on a different route. The first attempt gets 12 seconds to start and the backup gets 18 seconds. Multiple samples are arranged left to right, then top to bottom. The original question and sample times stay intact. No retry follows a refusal, rate limit, Retry-After header or partial stream.
* Deploy the vision directory, package files and vercel.json together with api/chat.js. The includeFiles rule packages the worker, OCR engine, trained data and decoder. No extra API key is required. Worker CPU and memory use count toward the host's limits.

## Agent plugins

Mac 5.0.2 can send `planOnly: true` for a self-contained Agent task. This selects a single Super VL reasoning response with no tool definitions and retains Agent metering. Other modes ignore this flag. The chat handler sends `X-Content-Type-Options: nosniff` and `Cache-Control: no-store, no-transform` so the Mac client can start displaying a plain-text response before the stream closes.

CS Agent is the only mode that receives server tool definitions. The server-side plugin registry is in `agent/plugins.js`; each plugin declares OpenRouter function schemas and an executor. The current allowlist contains:

- `calculate`: evaluates bounded arithmetic without using `eval` or executing code.
- `search_selected_documents`: searches excerpts from files attached or selected for the current chat. It cannot enumerate or read other files or folders.
- `github_public_read`: searches public repositories and reads public repository metadata, files, issues and pull requests. It cannot access private repositories or write to GitHub.

The gateway runs at most two tool rounds and four tool executions per chat request, then asks the model for a final answer with the same tool definitions and `tool_choice` set to `none`. Tool results are treated as source material. To add another server-deployed plugin, add a validated schema and executor to the registry and document the data it can access. Plugins are not dynamically downloaded or installed by users. Google Search is a free, explicit handoff to Chrome; the gateway does not call a hosted web-search service. The Mac app provides separate opt-in local integrations for a selected project folder, read-only Git summary, reviewed Chrome page text and app handoffs to Xcode and Microsoft Word. Those local integrations do not run through this gateway.

## Deployment

In Vercel, set the project Root Directory to `nova-copilot-gateway` so `api/chat.js` is exposed at `/api/chat`.

Set these server-side environment variables in Vercel:

- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`
- `OPENROUTER_API_KEY`

Keep the OpenRouter key only in Vercel. Never put it in the Mac app or commit it to this repository. The gateway checks the key at `/api/v1/key` for the app’s connection status. `UPSTREAM_CHAT_URL` and `VERCEL_AUTOMATION_BYPASS_SECRET` are not used by this gateway version.

The gateway streams OpenRouter Chat Completions events as plain UTF-8 text for compatible app clients. CS Agent now combines coding, Word drafting and tool-enabled support. It uses available error metadata to distinguish upstream provider rate limits from OpenRouter free-tier limits.

## Free-tier limits and data handling

OpenRouter's free model limit is 50 requests per day and 20 per minute for the key/account. Caelvyr's per-user quota does not increase that shared OpenRouter allowance, so everyone using this deployment shares it. Failed upstream requests and client cancellations release their Caelvyr reservation; OpenRouter may still count requests that reached its service.

Free model providers have their own data terms. The Fast, Hard Thinker and CS Agent routes use NVIDIA's free Nemotron endpoints, whose notice says not to send personal or confidential information. Avoid using free routes for sensitive documents or personal information. CS Agent tools search only text already supplied with that chat request; the provider receives the supplied excerpts, including any project or Chrome text the user reviewed and submitted.

The gateway uses one module-scoped HTTPS agent with keep-alive sockets and cached TLS sessions for Supabase and OpenRouter while a Vercel function instance is warm. Fluid Compute is enabled in `vercel.json`. `Server-Timing` reports Supabase auth, quota, and upstream-header durations; recycled instances may still need new connections.
