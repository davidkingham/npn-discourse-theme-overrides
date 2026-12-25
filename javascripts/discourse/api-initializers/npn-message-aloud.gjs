import { apiInitializer } from "discourse/lib/api";

// Has a message window read aloud as it opens, like "An error occurred" when a
// photograph can't be uploaded.
//
// A screen reader says the name of a window when it opens. Discourse names its message
// windows after their title, and most of them have none. So a member who listens to the
// forum heard nothing, and didn't know that a window had opened over the page.
// Without a title, the message itself becomes the name. Nothing looks different.
//
// The window tells that it's opening just before it takes the cursor, and the name has to
// be there by then. If the next message comes with a title into the same window, that
// title is the name, because it's first on the page.
//
// WHEN THIS CAN GO: once Discourse only looks for a title that is there. That's
// titleElementId in dialog-holder/services/dialog.js, and it doesn't on December 25, 2026.
// To hear it, take this file out on a test copy, turn a screen reader on and choose a text
// file where a photograph belongs.
export default apiInitializer(() => {
  document.addEventListener(
    "show",
    ({ target }) => {
      if (target.id !== "dialog-holder") {
        return;
      }
      const name = target.getAttribute("aria-labelledby");
      const message = target.querySelector(".dialog-body");
      if (name && message && !document.getElementById(name)) {
        message.id = name;
      }
    },
    true
  );
});
