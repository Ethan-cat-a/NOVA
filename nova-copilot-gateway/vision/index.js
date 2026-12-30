const { Worker } = require("node:worker_threads");

// Bound CPU and memory under concurrent serverless requests. A busy or
// inconclusive worker leaves the original images for the free vision route.
let active = 0;
async function processFrames(task, images, signal) {
  signal.throwIfAborted();
  if (active >= 2) return null;
  active++;
  let worker, timer, stop;
  try {
    worker = new Worker(require.resolve("./worker.js"), {
      workerData: { task, images }, env: {}, resourceLimits: { maxOldGenerationSizeMb: 128 },
    });
    return await new Promise(resolve => {
      stop = () => resolve(null);
      // Keep the single-image deadline. A clip can require up to four
      // separate OCR passes before a complete answer is possible.
      const ocrBudget = 4000 + 1250 * (new Set(images).size - 1);
      timer = setTimeout(stop, task === "ocr" ? Math.min(7750, ocrBudget) : 2000);
      signal.addEventListener("abort", stop, { once: true });
      worker.once("message", resolve);
      worker.once("error", stop);
      worker.once("exit", stop);
    });
  } catch {
    return null;
  } finally {
    clearTimeout(timer);
    if (stop) signal.removeEventListener("abort", stop);
    await worker?.terminate();
    active--;
    signal.throwIfAborted();
  }
}

function parsePrompt(text, count) {
  if (text.length > 600) return null;
  const movie = /^(\d{1,5}\.\d{2})s video sampled at (\d{1,5}\.\d{2}s(?:, \d{1,5}\.\d{2}s){0,3})\nCite sample times for observations\. Audio and events between samples are unavailable\.\n/.exec(text);
  let times;
  if (movie) {
    times = movie[2].split(", ");
    if (times.length !== count || times.some((t,i) => parseFloat(t) > Number(movie[1]) ||
        (i && parseFloat(t) <= parseFloat(times[i-1])))) return null;
    text = text.slice(movie[0].length);
  } else if (count === 1) text = text.replace(/^One photo\.\nDescribe what is visible\.\n/, "");
  const q = text.toLowerCase().trim().replace(/\s+/g, " ").replace(/[.!?]+$/, "")
    .replace(/^(?:(?:can|could) you )?(?:please )?/, "");
  // Match the whole task. Translation, interpretation, object colors and
  // format constraints outside this small grammar need a vision model.
  const target = "(?: (?:in|on|from|of) (?:(?:all|each|every|the|this|these) )?(?:provided |sampled |video )?(?:images?|photos?|pictures?|screenshots?|frames?|video|clip))?";
  const read = /^(?:(?:read|extract|list|copy|transcribe|quote|show) (?:all )?(?:the )?(?:visible )?(?:text|words(?: and numbers)?|writing|labels|captions)(?: visible)?|what (?:is written|text is visible)|ocr(?: this)?)/;
  const color = /^(?:(?:what (?:is|are)|identify|list|return|give me|name|show) )?(?:the )?(?:single )?(?:dominant|main) colou?rs?/;
  const order = "(?:,? in order| verbatim| exactly)?";
  const quote = "(?:[.,]? (?:quote|list|return) (?:them|it)(?: exactly)?(?: once)?" + order + ")?";
  const says = /^what does (?:this|(?:this|the) (?:image|picture|photo|screenshot|text)) say$/;
  const transcribe = /^(?:transcribe|ocr) (?:this|the) (?:image|picture|photo|screenshot)(?: verbatim)?$/;
  if (says.test(q) || transcribe.test(q) || new RegExp(read.source + target + order + quote + "$").test(q))
    return {task:"ocr", times};
  const names = /[.,]? (?:only )?colou?r names (?:only|separated by commas)$/;
  if (new RegExp(color.source + target + order + "$").test(q.replace(names, "")))
    return {task:"color", times, namesOnly:names.test(q)};
  return null;
}

async function extract(payload, signal) {
  const prompt = parsePrompt(payload.messages.at(-1).content, payload.images.length);
  if (!prompt || payload.messages.slice(0,-1).some(m => m.role === "user")) return null;
  const values = await processFrames(prompt.task, payload.images, signal);
  if (!values) return null;
  if (prompt.namesOnly) return values.join(", ");
  return values.map((value, i) => {
    const label = prompt.times?.[i] ?? (values.length > 1 ? "Frame " + (i+1) : "");
    return label ? label + " — " + value : value;
  }).join("\n");
}

async function singleImageMessages(messages, signal) {
  const last = messages.at(-1), [question, ...parts] = last.content;
  if (parts.length < 2) return messages;
  const url = await processFrames("sheet", parts.map(part => part.image_url.url), signal);
  if (!url) return messages;
  const guide = "One sheet contains " + parts.length + " samples in order, left to right then top to bottom. Match them to the listed times if provided. Ignore empty cells.\n";
  return [...messages.slice(0,-1), { ...last, content: [
    {type:"text", text:guide + question.text}, {type:"image_url", image_url:{url}},
  ] }];
}

module.exports = { extract, singleImageMessages };
