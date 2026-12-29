import { apiInitializer } from "discourse/lib/api";

// Keeps the text on a phone within two limits: never smaller than it was before it
// followed the phone's own setting, and no larger than 28px, the first of the
// iPhone's accessibility sizes. The largest of those is 53px, and at that size the
// menus and the editor don't fit on the screen. People can still pinch to zoom.
//
// The sizes themselves are in stylesheets/text-size.scss. They come from "font",
// which CSS can't limit, so this does it.
const SMALLEST = 16;
const LARGEST = 28;

// The same test for a phone as in text-size.scss.
const phone = window.matchMedia(
  "(pointer: coarse) and (width < 40rem), (pointer: coarse) and (height < 30rem)"
);

function keepWithinLimits() {
  const page = document.documentElement;
  page.style.removeProperty("font-size");

  if (!phone.matches) {
    return;
  }

  const size = parseFloat(getComputedStyle(page).fontSize);
  // These two are a member's own choice under Preferences, Interface, Text size.
  const choseSmaller =
    page.classList.contains("text-size-smaller") ||
    page.classList.contains("text-size-smallest");

  if (size > LARGEST) {
    page.style.fontSize = `${LARGEST}px`;
  } else if (size < SMALLEST && !choseSmaller) {
    page.style.fontSize = `${SMALLEST}px`;
  }
}

// An iPhone changes the text of an open page at once, and tells nobody. This hidden
// box has the phone's own size, so its width changes with the setting.
function watchThePhonesSetting() {
  const box = document.createElement("div");
  box.style.cssText =
    "position: absolute; visibility: hidden; font-size: medium; font: -apple-system-body; width: 1em;";
  box.setAttribute("aria-hidden", "true");
  document.body.append(box);
  new ResizeObserver(keepWithinLimits).observe(box);
}

export default apiInitializer((api) => {
  keepWithinLimits();
  watchThePhonesSetting();
  phone.addEventListener("change", keepWithinLimits);
  // For a member who has just changed their text size in Preferences.
  api.onPageChange(keepWithinLimits);
});
