import { apiInitializer } from "discourse/lib/api"

export default apiInitializer("1.9.0", () => {
  // Wait while the forum still runs the old component 36.
  if (document.querySelector('[data-theme-id="36"]')) {
    return
  }

  if (window.__npnDisableImageContextMenuAttached) return
  window.__npnDisableImageContextMenuAttached = true

  // No right-click menu on photographs in posts, or in the full-size viewer
  // (".pswp"). This is for everyone. It makes copying harder and can't prevent it.
  const handler = (e) => {
    const t = e.target
    if (!t || !(t instanceof Element)) return

    const isTargetImage =
      t.matches("img") &&
      (t.closest(".cooked") || t.closest(".lightbox") || t.closest(".pswp"))

    if (isTargetImage) {
      e.preventDefault()
    }
  }

  document.addEventListener("contextmenu", handler, { passive: false })
})