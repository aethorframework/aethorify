// Aethor touches on the Scalar API reference (the api_docs/rswag_scalar adapter of aethorify): at the
// top of the sidebar, the floating crystal (a link to aethorframework.org) and the app's name, the title
// of its OpenAPI document (data-app-name on <body>); at its foot, "Powered by Aethor", where only "Aethor"
// is a link, as only "Scalar" is in Scalar's credit next to it. Scalar
// renders the sidebar and may render it again, so both are put back whenever they are gone.
(function () {
  const SITE = "https://aethorframework.org/";
  const CREDIT = "Powered by Aethor";
  const name = document.body.dataset.appName || "API docs";

  function link(className) {
    const anchor = document.createElement("a");
    anchor.className = className;
    anchor.href = SITE;
    anchor.target = "_blank";
    anchor.rel = "noopener";
    return anchor;
  }

  function span(className) {
    const element = document.createElement("span");
    element.className = className;
    return element;
  }

  function brand() {
    const box = document.createElement("div");
    box.className = "aethor-brand";

    const mark = link("aethor-mark");
    mark.title = CREDIT;
    mark.setAttribute("aria-label", CREDIT);
    const lift = span("aethor-float");
    const crystal = document.createElement("img");
    crystal.src = "/aethor/aethor-logo.svg";
    crystal.alt = "";
    lift.append(crystal);
    mark.append(span("aethor-glow"), lift, span("aethor-shadow"));

    const title = span("aethor-name");
    title.textContent = name;
    title.title = name;
    box.append(mark, title);
    return box;
  }

  function credit() {
    const line = span("aethor-credit");
    const words = span("aethor-credit-text");
    words.textContent = "Powered by ";
    const anchor = link("aethor-credit-link");
    anchor.textContent = "Aethor";
    anchor.title = CREDIT;
    line.append(words, anchor);
    return line;
  }

  // One line at the foot, "Powered by Aethor · Scalar": our credit goes before Scalar's link, in the row of
  // the light/dark toggle, and Scalar's keeps its link with the name only.
  function credits() {
    const scalar = document.querySelector(".t-doc__sidebar .darklight-reference a:not(.aethor-credit-link)");
    if (!scalar) return;

    const line = scalar.parentElement;
    line.classList.add("aethor-credits");
    if (!line.querySelector(".aethor-credit")) line.insertBefore(credit(), scalar);
    if (scalar.textContent.trim() !== "Scalar") {
      scalar.textContent = "Scalar";
      scalar.title = "Powered by Scalar";
    }
  }

  function place() {
    const sidebar = document.querySelector(".t-doc__sidebar");
    if (sidebar && !sidebar.querySelector(".aethor-brand")) sidebar.prepend(brand());
    credits();
  }

  new MutationObserver(place).observe(document.body, { childList: true, subtree: true });
  place();
})();
