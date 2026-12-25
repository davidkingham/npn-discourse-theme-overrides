import { apiInitializer } from "discourse/lib/api";

// The heart under a post, by finger, on a screen as wide as an iPad. Discourse acts when
// the finger lifts, and again on the click that the browser sends right after. So taking
// a heart back puts it on again, and holding the heart shows the other reactions only
// until the finger lifts. On a phone Discourse leaves the click out. This does the same
// on wider screens. A mouse sends no touch, so nothing changes there.
const HEART = ".discourse-reactions-reaction-button";
// What the finger has to be on for Discourse to act when it lifts
const ACTS_ON_LIFT = `${HEART}, .reaction-button`;
const CLICK_FOLLOWS_WITHIN = 1000;

export default apiInitializer((api) => {
  const site = api.container.lookup("service:site");
  let lifted = null;

  document.addEventListener(
    "touchend",
    (event) => {
      const heart = event.target.matches?.(ACTS_ON_LIFT)
        ? event.target.closest(HEART)
        : null;
      lifted = heart ? { heart, at: event.timeStamp } : null;
    },
    { capture: true, passive: true }
  );

  document.addEventListener(
    "click",
    (event) => {
      const follows =
        site.desktopView &&
        lifted?.heart.contains(event.target) &&
        event.timeStamp - lifted.at < CLICK_FOLLOWS_WITHIN;
      lifted = null;

      if (follows) {
        event.stopPropagation();
      }
    },
    { capture: true }
  );
});
