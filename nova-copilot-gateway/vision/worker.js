// One short-lived worker per job. No network, persistent files or cross-user state.
const { parentPort, workerData } = require("node:worker_threads");
const { readFileSync } = require("node:fs");
const { gunzipSync } = require("node:zlib");
const jpeg = require("jpeg-js");

function decode(url) {
  const bytes = Buffer.from(url.slice(url.indexOf(",") + 1), "base64");
  const frame = jpeg.decode(bytes, {
    useTArray: true, maxResolutionInMP: 2.6, maxMemoryUsageInMB: 64, tolerantDecoding: false,
  });
  if (Math.max(frame.width, frame.height) > 1600) throw Error("Frame too large");
  return frame;
}

async function reader() {
  const core = await require("tesseract.js-core/tesseract-core-lstm.wasm.js")();
  const language = require.resolve("@tesseract.js-data/eng/4.0.0_best_int/eng.traineddata.gz");
  core.FS.writeFile("eng.traineddata", gunzipSync(readFileSync(language)));
  const api = new core.TessBaseAPI();
  if (api.Init(null, "eng", 1)) throw Error("OCR unavailable");
  api.SetPageSegMode(6); // A single block, including isolated captions.
  return ({ width, height, data }) => {
    // Pass only bounded, decoded pixels to Leptonica as an in-memory grayscale PGM.
    const gray = Buffer.alloc(width * height);
    for (let i = 0, p = 0; i < gray.length; i++, p += 4)
      gray[i] = (77 * data[p] + 150 * data[p+1] + 29 * data[p+2]) >> 8;
    core.FS.writeFile("/input", Buffer.concat([Buffer.from("P5\n" + width + " " + height + "\n255\n"), gray]));
    if (api.SetImageFile(1, 0)) return null;
    const text = api.GetUTF8Text().trim();
    const confidence = api.MeanTextConf();
    api.Clear();
    return confidence >= 80 && text.length <= 4000 && /[a-z0-9]/i.test(text) ? text : null;
  };
}

// Name broad hues only when one category covers a clear majority of the frame.
function dominant({ data }) {
  const hues = ["red","orange","yellow","green","cyan","blue","purple","pink","black","gray","white"];
  const counts = Array(hues.length).fill(0);
  for (let p = 0; p < data.length; p += 4) {
    const r = data[p], g = data[p+1], b = data[p+2];
    const max = Math.max(r,g,b), range = max - Math.min(r,g,b);
    if (max < 32) { counts[8]++; continue; }
    if (range < max * 0.16) { counts[max > 224 ? 10 : 9]++; continue; }
    const h = (360 + 60 * (max === r ? (g-b)/range : max === g ? 2+(b-r)/range : 4+(r-g)/range)) % 360;
    counts[h < 15 || h >= 345 ? 0 : h < 45 ? 1 : h < 75 ? 2 : h < 165 ? 3 :
      h < 195 ? 4 : h < 255 ? 5 : h < 300 ? 6 : 7]++;
  }
  const most = Math.max(...counts);
  return most > 0.6 * (data.length / 4) ? hues[counts.indexOf(most)] : null;
}

// A single image for providers with a one-image limit. Preserve aspect ratio
// and leave a dark gutter between the chronological, row-major samples.
function sheet(images) {
  const size = 640, width = size * 2, height = size * Math.ceil(images.length / 2);
  const data = Buffer.alloc(width * height * 4);
  images.forEach((url, index) => {
    const frame = decode(url);
    const scale = Math.min((size - 8) / frame.width, (size - 8) / frame.height);
    const w = Math.round(frame.width * scale), h = Math.round(frame.height * scale);
    if (!w || !h) throw Error("Frame too narrow for sheet");
    const left = index % 2 * size + Math.floor((size-w)/2);
    const top = Math.floor(index/2) * size + Math.floor((size-h)/2);
    for (let y = 0; y < h; y++) {
      const row = Math.floor(y / scale) * frame.width;
      for (let x = 0; x < w; x++) {
        const src = (row + Math.floor(x / scale)) * 4;
        const dst = ((top+y)*width + left+x) * 4;
        for (let k = 0; k < 4; k++) data[dst+k] = frame.data[src+k];
      }
    }
  });
  return "data:image/jpeg;base64," + jpeg.encode({data, width, height}, 82).data.toString("base64");
}

async function run({ task, images }) {
  if (task === "sheet") return sheet(images);
  const inspect = task === "ocr" ? await reader() : dominant;
  const results = [];
  // A stationary scene can repeat. Decode each identical JPEG once per
  // request but retain every timestamp, even for repeated captions.
  const seen = new Map();
  for (const image of images) {
    const value = seen.get(image) ?? inspect(decode(image));
    seen.set(image, value);
    if (!value) return null; // Never claim success for an incomplete clip.
    results.push(value);
  }
  return results;
}

run(workerData).then(result => parentPort.postMessage(result)).catch(() => parentPort.postMessage(null));
