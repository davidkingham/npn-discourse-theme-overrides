import { apiInitializer } from "discourse/lib/api";
// "optional" as in npn-icon-retry.gjs: without this file the rest still works.
import * as draftModel from "discourse/models/draft" with { discourseImport: "optional" };
import { ask } from "../lib/look-on-the-forum";
import { isDrop } from "../lib/notice-a-drop";

// Stops a false alarm once the connection is back: "Draft is being edited in another
// window. Please reload this page."
//
// Discourse numbers every save of a draft, to notice when two windows change the same
// one. It counts on also when a save fails because there's no connection. The next save
// then has the wrong number, and Discourse blames another window for it. So after a
// failed save, this asks the forum for the right number first. If the forum's number is
// the higher one, there really was another window, and the message still comes.
//
// WHEN THIS CAN GO: once Discourse puts the number back itself. That's in saveDraft() of
// models/composer.ts, and it doesn't on December 23, 2026. To see it on a test copy, take
// this file out, write something and wait for the draft, turn the network off, write
// more, wait, turn it on again and write more.
export default apiInitializer(() => {
  const Draft = draftModel.default;
  const save = Draft?.save;
  if (!save) {
    return;
  }

  const unsure = new Set();

  Draft.save = async function (key, number, ...others) {
    if (unsure.has(key)) {
      const { draft_sequence } = await ask(`/drafts/${key}.json`);
      number = Math.min(number, draft_sequence);
    }

    try {
      const result = await save.call(this, key, number, ...others);
      unsure.delete(key);
      return result;
    } catch (error) {
      if (isDrop(error)) {
        unsure.add(key);
      }
      throw error;
    }
  };
});
