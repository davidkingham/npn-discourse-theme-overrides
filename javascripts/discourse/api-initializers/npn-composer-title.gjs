import Component from "@glimmer/component";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import { apiInitializer } from "discourse/lib/api";

const focusTitle = modifier((element, [wanted]) => {
  if (wanted) {
    element.closest(".title-input")?.querySelector("input")?.focus();
  }
});

// A new topic starts with the cursor in its title. But Discourse gives the title
// the cursor only after everything has rendered, and by then the plain text
// editor has seen that nothing has the cursor and claims it a moment later. On
// a phone the text then slides over the title and category. That happens when a
// link opened the composer, since a pressed button keeps the cursor. So the
// title takes the cursor here as soon as it renders, and the text leaves it.
class TitleFirst extends Component {
  @service composer;

  // Read once, like Discourse's own title does, so nothing moves the cursor later.
  wanted = this.composer.focusTarget === "title";

  <template><span hidden {{focusTitle this.wanted}}></span></template>
}

export default apiInitializer((api) => {
  api.renderInOutlet("after-composer-title-input", TitleFirst);
});
