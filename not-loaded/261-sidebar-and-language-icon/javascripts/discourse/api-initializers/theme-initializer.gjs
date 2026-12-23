// javascripts/discourse/api-initializers/replace-icons.js
import { apiInitializer } from "discourse/lib/api"

export default apiInitializer("1.9.0", (api) => {
  // Always replace chat icon
  api.replaceIcon("d-chat", "npnmessage")

  // Desktop-only replacements
  if (window.matchMedia("(min-width: 768px)").matches) {
    api.replaceIcon("bars", "npnsidebar")
    api.replaceIcon("globe", "npnlanguage")
  }
})