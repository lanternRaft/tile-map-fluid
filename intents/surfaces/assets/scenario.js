(() => {
  if (window.parent === window) return;

  document.documentElement.classList.add("embedded");
  const scenario = document.querySelector(".scenario");
  const localFile = location.protocol === "file:";
  const parentOrigin = localFile ? "*" : location.origin;
  const text = [
    scenario.querySelector("h1").textContent,
    scenario.querySelector(".requirement").textContent,
    scenario.querySelector(".steps").textContent,
    scenario.querySelector(".diagram").textContent,
  ].join(" ");

  function sendHeight() {
    const height = Math.ceil(scenario.getBoundingClientRect().height);
    if (height > 0) {
      window.parent.postMessage({type: "intent-height", height}, parentOrigin);
    }
  }

  function sendScenario() {
    window.parent.postMessage({type: "intent-scenario", text}, parentOrigin);
    sendHeight();
  }

  window.addEventListener("message", event => {
    if (event.source !== window.parent) return;
    if (event.origin !== location.origin && !(localFile && event.origin === "null")) return;
    if (event.data?.type === "intent-request") sendScenario();
  });

  new ResizeObserver(sendHeight).observe(scenario);
  sendScenario();
})();
