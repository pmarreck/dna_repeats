// Keep the whole fallback until Elm has accepted the inline illustration.
(() => {
  const fallback = document.getElementById("fallback")
  const host = document.createElement("div")
  let flags = null
  try {
    flags = {
      ...JSON.parse(document.getElementById("frontmatter").textContent).example,
      hash: location.hash,
      picture: fallback.querySelector(".chart img").src,
      graphic: fallback.querySelector(".mini svg").outerHTML,
      corpus: document.getElementById("corpus").textContent
    }
  } catch {
    // The Elm decoder renders the error for missing or malformed data.
  }
  try {
    const app = Elm.Main.init({node: host.appendChild(document.createElement("div")), flags})
    if (!host.querySelector("#interactive")) {
      fallback.before(host)
      return
    }
    const changed = () => app.ports.fragmentChanged.send(location.hash)
    fallback.replaceWith(host.firstElementChild)
    window.addEventListener("hashchange", changed)
    window.addEventListener("pagehide", function dispose(event) {
      if (event.persisted) return
      window.removeEventListener("hashchange", changed)
      window.removeEventListener("pagehide", dispose)
    })
  } catch {
    document.getElementById("startup-error").hidden = false
  }
})()
