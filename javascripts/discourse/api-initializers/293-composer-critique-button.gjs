// javascripts/discourse/api-initializers/ideas-for-critique-button.js
import { apiInitializer } from "discourse/lib/api"

export default apiInitializer("1.9.0", (api) => {
  // Wait while the forum still runs the old component 293.
  if (document.querySelector('[data-theme-id="293"]')) {
    return
  }

  api.onToolbarCreate((toolbar) => {
    toolbar.addButton({
      id: "fal-lightbulb-on",
      group: "fontStyles",
      title: "Ideas for Critique",
      icon: "fal-lightbulb-on",
      perform: () => {
        window.open(
          "https://community.naturephotographers.network/t/ideas-for-critique/40906",
          "_blank"
        )?.focus()
      },
    })
  })
})