import { apiInitializer } from "discourse/lib/api";
// "optional" as in npn-icon-retry.gjs: without this file the rest still works.
import * as draftModel from "discourse/models/draft" with {
  discourseImport: "optional",
};
import { ask } from "../lib/look-on-the-forum";
import { isDrop } from "../lib/notice-a-drop";

// Stops a false alarm once the connection is back: "Draft is being edited in another
// window. Please reload this page."
//
// Discourse numbers every save of a draft, to notice when two windows change the same
// one. It counts on also when a save fails because there's no connection. The next save
// then has the wrong number, and Discourse blames another window for it. So after a
// failed save, this goes on with the number of that save.
//
// If the forum still says that the number is wrong, this looks at the draft that it has.
// None, or one that was saved from here while only the answer got lost, can safely be
// replaced. Any other draft really comes from another window. Then nothing is
// overwritten, and Discourse's message comes as always.
//
// WHEN THIS CAN GO: once Discourse puts the number back itself. That's in saveDraft() of
// models/composer.ts, and it doesn't on December 23, 2026. To see it on a test copy, take
// this file out, write something and wait for the draft, turn the network off, write
// more, wait, turn it on again and write more.
export default apiInitializer((api) => {
  const Draft = draftModel.default;
  const save = Draft?.save;
  if (!save) {
    return;
  }

  // For each draft that the connection dropped on: the number of the first save that
  // failed, and what was in the saves that may have reached the forum.
  const dropped = new Map();
  const remember = (key) => {
    if (!dropped.has(key)) {
      dropped.set(key, { tried: [] });
    }
    return dropped.get(key);
  };

  // A post that got through takes its draft away, and that changes the number too.
  // npn-dropped-connection.gjs tells when a post may have.
  api.onAppEvent("npn:sending-dropped", remember);

  Draft.save = async function (key, number, data, ...others) {
    const attempt = async (asNumber) => {
      try {
        const result = await save.call(this, key, asNumber, data, ...others);
        dropped.delete(key);
        return result;
      } catch (error) {
        if (isDrop(error)) {
          const known = remember(key);
          known.number ??= asNumber;
          known.tried.push(
            typeof data === "string" ? data : JSON.stringify(data)
          );
        }
        throw error;
      }
    };

    const before = dropped.get(key);
    try {
      return await attempt(before?.number ?? number);
    } catch (error) {
      if (error?.jqXHR?.status === 409 && before) {
        const { draft, draft_sequence } = await ask(`/drafts/${key}.json`);
        if (!draft || before.tried.includes(draft)) {
          return attempt(draft_sequence);
        }
      }
      throw error;
    }
  };
});
