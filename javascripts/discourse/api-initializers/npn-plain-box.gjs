import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
// "optional" as in npn-icon-retry.gjs: without these files the rest still works.
import * as plainEditor from "discourse/components/composer/textarea-editor" with {
  discourseImport: "optional",
};
import { apiInitializer } from "discourse/lib/api";
import * as richEditor from "discourse/lib/load-rich-editor" with {
  discourseImport: "optional",
};
import { i18n } from "discourse-i18n";

// Makes sure that the reply box always has somewhere to write. The same goes for a new
// topic, a private message and an edit, since they all open in that box.
//
// The rich editor is a file of its own, which Discourse asks for when the box opens. When
// that file was lost on the way, the box had nowhere to write and didn't say why. In
// Safari it stayed so until the next reload, because Safari doesn't ask again for a file
// like this that failed once. Now the plain editor takes its place, with a line above it.
//
// The same happens when nothing has come after ten seconds. The plain editor then stays
// for as long as the box is open, so that nothing moves under someone who is writing.
//
// Drafts and the member's own choice of editor stay as they are. The switch between the
// two editors is still there, and it tries again. If that fails, the line says so.
//
// WHEN THIS CAN GO: once Discourse does this itself. That's setupEditorMode() and
// toggleRichEditor() in ui-kit/d-editor.gjs, and they don't on December 25, 2026. To see
// it, take this file out on a test copy, block the file whose name starts with
// "prosemirror-editor" in the browser, and press Reply. If Discourse changes the parts
// used here, the box goes on as Discourse has it.
let patience = 10000;

class ReplyBox {
  @tracked hasLostEditor = false;
}
const replyBox = new ReplyBox();

// Once the file is there, the browser keeps it until the next reload. From then on,
// everything goes Discourse's own way, at Discourse's own pace.
let isRichEditorHere = false;

async function richEditorLoads() {
  let timer;
  const silence = new Promise((_, reject) => {
    timer = setTimeout(() => {
      // The browser goes on waiting for the same answer, so the next box needn't.
      patience = 1000;
      reject(new Error("No answer"));
    }, patience);
  });

  try {
    await Promise.race([richEditor.default(), silence]);
    isRichEditorHere = true;
    return true;
  } catch (error) {
    // eslint-disable-next-line no-console
    console.warn("The rich editor didn't load.", error);
    return false;
  } finally {
    clearTimeout(timer);
  }
}

// The empty part is always there, because a screen reader only reads out what is added
// to a part that it already knows.
class PlainBoxLine extends Component {
  static shouldRender({ editorType }) {
    return editorType === "composer";
  }

  <template>
    <div class="npn-plain-box" role="status">
      {{#if replyBox.hasLostEditor}}
        <p>{{i18n (themePrefix "plain_box")}}</p>
      {{/if}}
    </div>
  </template>
}

export default apiInitializer((api) => {
  if (!richEditor.default || !plainEditor.default) {
    return;
  }

  api.modifyClass(
    "component:d-editor",
    (Superclass) =>
      class extends Superclass {
        // Discourse uses this editor in other places too. They stay as they are.
        get isInReplyBox() {
          return this.outletArgs?.editorType === "composer";
        }

        async setupEditorMode() {
          if (this.isInReplyBox && !isRichEditorHere) {
            const wantsRich =
              this.forceEditorMode ?? this.currentUser?.useRichEditor;
            if (wantsRich && !(await richEditorLoads())) {
              if (!this.isDestroying) {
                this.editorComponent = plainEditor.default;
                replyBox.hasLostEditor = true;
              }
              return;
            }
          }

          return super.setupEditorMode(...arguments);
        }

        @action
        async toggleRichEditor() {
          if (
            this.isInReplyBox &&
            !isRichEditorHere &&
            !this.isRichEditorEnabled
          ) {
            const isLost = !(await richEditorLoads());
            if (this.isDestroying) {
              return;
            }

            replyBox.hasLostEditor = isLost;
            if (isLost) {
              return;
            }
          }

          return super.toggleRichEditor(...arguments);
        }

        // The next box starts without the line.
        willDestroyElement() {
          super.willDestroyElement(...arguments);
          if (this.isInReplyBox) {
            replyBox.hasLostEditor = false;
          }
        }
      }
  );

  api.renderInOutlet("after-d-editor", PlainBoxLine);
});
