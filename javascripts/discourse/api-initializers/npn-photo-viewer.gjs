import { apiInitializer } from "discourse/lib/api";

// Decides who sees Download and Original image in the full-size photo viewer.
// The page gets a mark, and the rule in moved/51-hide-elements.scss hides the
// two buttons where the mark is. This makes copying a photograph harder. It
// can't prevent it, because every photograph on a page has been sent already.
//
// It doesn't wait for the old component 51, because that one has no effect on
// today's viewer.
export default apiInitializer((api) => {
  const user = api.getCurrentUser();

  // Admins, moderators and members at trust level 2 and up keep both buttons.
  if (user && (user.staff || user.trust_level >= 2)) {
    return;
  }

  const page = document.documentElement;
  page.classList.add("npn-no-photo-saving");

  // Guests have no photographs of their own here.
  if (!user) {
    return;
  }

  // A member who posted a photograph can still save it. The viewer only opens
  // with a click on the photograph's link, also when a script opens it, and it
  // only shows photographs of the same post. So the link says whose it is.
  const isOwnPhoto = (link) => {
    // Someone else's words and photographs, quoted in the member's own post.
    if (link.closest("aside.quote")) {
      return false;
    }

    const post = link.closest("article[data-user-id]");
    if (post) {
      return Number(post.dataset.userId) === user.id;
    }

    // "View the project" opens links that aren't inside the post. In a topic
    // the project is its author's. Anywhere else it's the form where the member
    // puts together a project of their own.
    if (link.closest(".npn-project-viewer-source")) {
      const inTopic = api.container
        .lookup("service:router")
        .currentRouteName?.startsWith("topic.");
      const topic = api.container.lookup("controller:topic").model;
      return !inTopic || topic?.user_id === user.id;
    }

    return false;
  };

  // "true" means that this runs before the viewer's own click handler.
  document.addEventListener(
    "click",
    (event) => {
      const link = event.target.closest?.(".lightbox");
      if (link) {
        page.classList.toggle("npn-own-photo", isOwnPhoto(link));
      }
    },
    true
  );
});
