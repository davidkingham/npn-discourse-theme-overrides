import Component from "@glimmer/component";
import { apiInitializer } from "discourse/lib/api";
import { longDate } from "discourse/lib/formatter";
import { i18n } from "discourse-i18n";

// The pencil at the top of an edited post opens the post's history. For people who can't
// open that history, a press on the pencil does nothing. They get the word "Edited" in
// its place. Everyone else keeps the pencil.
//
// The date of the edit shows under the mouse, as it does on the pencil. A screen reader
// reads one sentence in place of the word, "post last edited on" with the date. Both use
// Discourse's own words. The word's color is in stylesheets/topics.scss.
//
// WHEN THIS CAN GO: once Discourse leaves out a pencil that does nothing. That's
// components/post/meta-data/edits-indicator.gjs, and it doesn't on December 29, 2026.
class Edited extends Component {
  get lastEditedOn() {
    return i18n("post.last_edited_on", {
      dateTime: longDate(new Date(this.args.post.updated_at)),
    });
  }

  <template>
    <div class="post-info npn-edited">
      <span aria-hidden="true" title={{this.lastEditedOn}}>
        {{i18n (themePrefix "edited")}}
      </span>
      <span class="sr-only">{{this.lastEditedOn}}</span>
    </div>
  </template>
}

export default apiInitializer((api) => {
  api.registerValueTransformer(
    "post-meta-data-infos",
    ({ value: infos, context: { post, metaDataInfoKeys } }) => {
      // The same test as in Discourse's pencil. A wiki post that nobody has changed yet
      // has a pencil too, which opens the editor, so that one stays.
      if (post.version > 1 && !post.can_view_edit_history) {
        infos.replace(metaDataInfoKeys.EDITS_INDICATOR, Edited);
      }
    }
  );
});
