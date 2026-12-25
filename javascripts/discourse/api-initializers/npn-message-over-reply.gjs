import { apiInitializer } from "discourse/lib/api";

// When a reply can't be posted, Discourse puts a message over the reply box. On an
// iPhone or iPad, the page then stood still for many seconds before the message came.
//
// Two parts of Discourse wanted the cursor at the same time. The message window takes
// it, so that people can press its button. The rich editor takes it back every time it
// hears that it got the cursor, to stop the page from jumping. They called each other
// until the browser gave up.
//
// The message window is always first. So when the news reaches the reply box, this looks
// whether the cursor is still there. If it isn't, the news is old, and the editor doesn't
// get it. At every other time the cursor is there, and nothing changes.
//
// WHEN THIS CAN GO: once Discourse's rich editor looks for itself. That's "focus" under
// handleDOMEvents in prosemirror-editor.gts, and it doesn't on December 25, 2026. To see
// it, take this file out on a test copy and send a reply that the forum refuses. It
// needs an iPhone or iPad. Chrome doesn't stand still, even if it says that it's one.
export default apiInitializer((api) => {
  if (!api.container.lookup("service:capabilities")?.isIOS) {
    return;
  }

  const stopOldNews = (event) => {
    if (event.target !== document.activeElement) {
      event.stopPropagation();
    }
  };

  // Adding the same listener again changes nothing, so it's there once.
  api.onAppEvent("composer:opened", () =>
    document
      .querySelector("#reply-control")
      ?.addEventListener("focus", stopOldNews, true)
  );
});
