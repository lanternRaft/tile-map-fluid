const input = document.getElementById("find");
const status = document.getElementById("search-status");
const empty = document.getElementById("no-results");
const sections = [...document.querySelectorAll(".capability")].map(section => ({
  element: section,
  title: section.querySelector("h2").textContent,
  count: section.querySelector(".section-count"),
  frames: [...section.querySelectorAll("iframe")],
}));
const links = [...document.querySelectorAll(".capabilities a")];
const localFile = location.protocol === "file:";
const siblingOrigin = location.origin;
const targetOrigin = localFile ? "*" : location.origin;
const indexedText = new Map();

function normalize(text) {
  return text.toLowerCase().replace(/\s+/g, " ").trim();
}

function filterScenarios() {
  const query = normalize(input.value);
  let total = 0;

  for (const section of sections) {
    let visible = 0;
    for (const frame of section.frames) {
      const text = [section.title, frame.title, frame.dataset.requirement, indexedText.get(frame)].join(" ");
      const match = normalize(text).includes(query);
      frame.closest(".scenario-slot").hidden = !match;
      visible += Number(match);
    }
    section.element.hidden = visible === 0;
    section.count.textContent = visible + (visible === 1 ? " scenario" : " scenarios");
    total += visible;
  }

  status.textContent = total + (total === 1 ? " matching scenario" : " matching scenarios");
  empty.hidden = total !== 0;
}

const frames = sections.flatMap(section => section.frames);
const frameByWindow = new Map(frames.map(frame => [frame.contentWindow, frame]));

window.addEventListener("message", event => {
  if (event.origin !== siblingOrigin && !(localFile && event.origin === "null")) return;
  const frame = frameByWindow.get(event.source);
  if (!frame) return;

  const message = event.data;
  if (message?.type === "intent-height" && Number.isSafeInteger(message.height) && message.height > 0) {
    frame.height = message.height;
  }
  if (message?.type === "intent-scenario" && typeof message.text === "string") {
    indexedText.set(frame, message.text);
    if (input.value) filterScenarios();
  }
});

for (const frame of frames) {
  const requestScenario = () => {
    frame.contentWindow.postMessage({type: "intent-request"}, targetOrigin);
  };
  frame.addEventListener("load", requestScenario);
  requestScenario();
}

function markCapability() {
  const target = document.getElementById(location.hash.slice(1));
  const section = target?.closest(".capability");
  for (const link of links) {
    if (section && link.hash === "#" + section.id) link.setAttribute("aria-current", "location");
    else link.removeAttribute("aria-current");
  }
}

input.addEventListener("input", filterScenarios);
for (const link of links) {
  link.addEventListener("click", () => {
    if (!input.value) return;
    input.value = "";
    filterScenarios();
  });
}
window.addEventListener("hashchange", markCapability);
markCapability();
input.closest("label").hidden = false;
