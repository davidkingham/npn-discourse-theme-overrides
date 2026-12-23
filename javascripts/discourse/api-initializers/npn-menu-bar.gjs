import { apiInitializer } from "discourse/lib/api";
import oldComponentIsOn from "../lib/old-component";

// Makes the menus in the bar at the top open with a tap, a click or the keyboard.
//
// The component "Header Submenus 3.0" opens its menus only under the mouse, and
// its headings aren't links. So a click or the keyboard does nothing, and on a
// phone there's no sure way to close a menu. This puts a see-through button over
// each heading that opens and closes its menu and says whether it is open
// (aria-expanded). The menu also closes on Escape, on a press elsewhere, and when
// the page changes. The mouse still opens the menus as before.
//
// The styles of the button and the open menu are in stylesheets/header.scss.

// Touch screens, where a tap leaves things "under the mouse".
const TOUCH = "(hover: none), (pointer: coarse)";

const ITEM = ".top-menu .menu-item";
const OPEN = "npn-menu-open";

export default apiInitializer((api) => {
  if (oldComponentIsOn(342)) {
    return;
  }

  function setOpen(item, open) {
    item.classList.toggle(OPEN, open);
    item
      .querySelector(":scope > .npn-menu-toggle")
      ?.setAttribute("aria-expanded", open ? "true" : "false");
  }

  function closeAll(except) {
    document.querySelectorAll(`${ITEM}.${OPEN}`).forEach((item) => {
      if (item !== except) {
        setOpen(item, false);
      }
    });
  }

  function addButtons() {
    document.querySelectorAll(ITEM).forEach((item, index) => {
      const dropdown = item.querySelector(":scope > .d-header-dropdown");
      if (!dropdown || item.querySelector(":scope > .npn-menu-toggle")) {
        return;
      }
      dropdown.id ||= `npn-top-menu-${index}`;
      const button = document.createElement("button");
      button.type = "button";
      button.className = "npn-menu-toggle";
      button.setAttribute("aria-expanded", "false");
      button.setAttribute("aria-controls", dropdown.id);
      const heading = [...item.childNodes]
        .filter((node) => node.nodeType === Node.TEXT_NODE)
        .map((node) => node.textContent.trim())
        .join(" ")
        .trim();
      button.setAttribute("aria-label", item.getAttribute("title") || heading);
      item.prepend(button);
      // Without its styles, there would be a grey button beside each heading, or
      // one stretched over the whole bar. That's worse than none, so take it out
      // again.
      if (
        getComputedStyle(button).position !== "absolute" ||
        getComputedStyle(item).position === "static"
      ) {
        button.remove();
      }
    });
  }

  // A tap or click on a heading opens or closes its menu: on its button, or
  // on the heading itself if the top bar was redrawn and the button isn't
  // back yet. Choosing a link in a menu closes it.
  document.addEventListener("click", (event) => {
    const item = event.target.closest?.(ITEM);
    if (!item) {
      return;
    }
    if (event.target.closest(".d-header-dropdown")) {
      if (event.target.closest(".submenu-link")) {
        closeAll();
      }
      return;
    }
    addButtons();
    const open = !item.classList.contains(OPEN);
    closeAll(item);
    setOpen(item, open);
  });

  // A press anywhere outside an open menu closes it. pointerdown, rather than
  // click, also catches a touch that starts a scroll, and doesn't depend on
  // the browser sending a click for a tap on plain text.
  document.addEventListener(
    "pointerdown",
    (event) => {
      if (!event.target.closest?.(`${ITEM}.${OPEN}`)) {
        closeAll();
      }
    },
    { capture: true, passive: true }
  );

  document.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") {
      return;
    }
    const focused = event.target.closest?.(`${ITEM}.${OPEN}`);
    closeAll();
    focused?.querySelector(":scope > .npn-menu-toggle")?.focus();
  });

  // With a mouse, moving onto another heading shows its menu by hover, so
  // close a menu that was opened by a click rather than show both. On touch
  // screens hover shows no menu, so there's nothing to close.
  document.addEventListener("pointerover", (event) => {
    if (event.pointerType !== "mouse" || matchMedia(TOUCH).matches) {
      return;
    }
    const item = event.target.closest?.(ITEM);
    if (item) {
      closeAll(item);
    }
  });

  document.addEventListener("focusout", (event) => {
    const item = event.target.closest?.(`${ITEM}.${OPEN}`);
    if (item && !item.contains(event.relatedTarget)) {
      setOpen(item, false);
    }
  });

  api.onPageChange(() => {
    addButtons();
    closeAll();
  });
});
