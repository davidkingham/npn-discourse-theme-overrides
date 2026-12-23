import { apiInitializer } from "discourse/lib/api"

export default apiInitializer("1.9.0", () => {
  if (window.__npnDisableImageContextMenuAttached) return
  window.__npnDisableImageContextMenuAttached = true

  const handler = (e) => {
    const t = e.target
    if (!t || !(t instanceof Element)) return

    const isTargetImage =
      t.matches("img") &&
      (t.closest(".cooked") || t.closest(".lightbox") || t.classList.contains("mfp-img"))

    if (isTargetImage) {
      e.preventDefault()
    }
  }

  document.addEventListener("contextmenu", handler, { passive: false })
})