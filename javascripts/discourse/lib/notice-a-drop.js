// "optional" as in npn-icon-retry.gjs: without this file the rest still works.
import * as sessionModel from "discourse/models/session" with {
  discourseImport: "optional",
};
import { ask } from "./look-on-the-forum";

// Discourse needs a security token to send anything, and asks for a new one if it has
// none. If that request drops, everything that is sent later waits for it for good. So
// this gets the token itself, in a way that ends.
async function getToken() {
  const Session = sessionModel.default;
  if (Session?.currentProp && !Session.currentProp("csrfToken")) {
    const { csrf } = await ask("/session/csrf");
    Session.currentProp("csrfToken", csrf);
  }
}

// Discourse sends every request through jQuery, and jQuery tells the page when one
// fails. This listens for that while one request is on its way.
//
// "send" starts the request and returns its promise. "method" and "path" say which
// request it is, like "POST" and "/posts". The promise that comes back does the same
// as Discourse's own, and it also fails when the connection drops.
export default async function noticeADrop(send, method, path) {
  const jQuery = window.jQuery;
  if (!jQuery) {
    return send();
  }

  await getToken();

  let listener;
  const dropped = new Promise((_, reject) => {
    listener = (event, jqXHR, { type, url }) => {
      const { pathname } = new URL(url, window.location.href);
      // 0 means that no answer came at all. The forum's own errors have a number.
      if (jqXHR.status === 0 && type === method && pathname.startsWith(path)) {
        reject({ jqXHR, textStatus: "error" });
      }
    };
    jQuery(document).on("ajaxError", listener);
  });

  return Promise.race([send(), dropped]).finally(() =>
    jQuery(document).off("ajaxError", listener)
  );
}

export function isDrop(error) {
  return error?.jqXHR?.status === 0;
}
