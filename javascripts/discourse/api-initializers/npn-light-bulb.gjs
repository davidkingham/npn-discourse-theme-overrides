import { apiInitializer } from "discourse/lib/api";
import oldComponentIsOn from "../lib/old-component";

// The light bulb in the editor's row of buttons. It opens the topic Ideas for
// Critique in a new tab. Its color is in stylesheets/editor.scss.
export default apiInitializer((api) => {
  if (oldComponentIsOn(293)) {
    return;
  }

  api.onToolbarCreate((toolbar) => {
    toolbar.addButton({
      id: "fal-lightbulb-on",
      group: "fontStyles",
      // The words are in locales/en.yml. Discourse looks a title up as a
      // translation, and shows its raw name when there is none.
      title: themePrefix("ideas_for_critique"),
      icon: "fal-lightbulb-on",
      perform: () => {
        window.open("/t/ideas-for-critique/40906", "_blank")?.focus();
      },
    });
  });
});
