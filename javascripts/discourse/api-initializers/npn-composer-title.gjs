import Component from "@glimmer/component";
import { action } from "@ember/object";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import { service } from "@ember/service";
import { apiInitializer } from "discourse/lib/api";

// A new topic starts with the cursor in its title. But Discourse gives the title
// the cursor only after everything has rendered, and by then the plain text
// editor has seen that nothing has the cursor and claims it a moment later. On
// a phone the text then slides over the title and category. That happens when a
// link opened the composer, since a pressed button keeps the cursor. So the
// title takes the cursor here as soon as it renders, and the text leaves it.
class TitleFirst extends Component {
  @service composer;

  // did-insert runs once and never again. A modifier made with ember-modifier
  // would run again whenever something read in it changes. Focusing runs
  // Discourse's own handlers, and they read the draft, so choosing a category
  // would pull the cursor back to the title.
  @action
  focusTitle(element) {
    if (this.composer.focusTarget === "title") {
      element.closest(".title-input")?.querySelector("input")?.focus();
    }
  }

  <template>
    <span hidden {{didInsert this.focusTitle}}></span>
  </template>
}

export default apiInitializer((api) => {
  api.renderInOutlet("after-composer-title-input", TitleFirst);
});
