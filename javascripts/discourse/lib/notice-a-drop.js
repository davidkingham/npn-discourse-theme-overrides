// Discourse sends every request through jQuery, and jQuery tells the page when one
// fails. This listens for that while one request is on its way.
//
// "send" starts the request and returns its promise. "method" and "path" say which
// request it is, like "POST" and "/posts". The promise that comes back does the same
// as Discourse's own, and it also fails when the connection drops.
export default function noticeADrop(send, method, path) {
  const jQuery = window.jQuery;
  if (!jQuery) {
    return send();
  }

  // Discourse sometimes asks for a security token first. When that request drops,
  // the real one is never sent.
  const isOurs = ({ type, url }) => {
    const { pathname } = new URL(url, window.location.href);
    return (
      (type === method && pathname.startsWith(path)) ||
      pathname.endsWith("/session/csrf")
    );
  };

  let listener;
  const dropped = new Promise((_, reject) => {
    listener = (event, jqXHR, request) => {
      // 0 means that no answer came at all. The forum's own errors have a number.
      if (jqXHR.status === 0 && isOurs(request)) {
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
