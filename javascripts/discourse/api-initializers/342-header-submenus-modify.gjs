import { apiInitializer } from "discourse/lib/api";

// NPN header menu fix, version 2 (Dec 21, 2026).
//
// The "header submenus 3.0" top bar opens its menus only on CSS :hover, and
// each heading is an <a> with no address. So a click or the keyboard does
// nothing, and on a phone a menu shows only by hover, with no sure way to
// close it. This puts an invisible button over each heading that opens and
// closes its menu, says whether it is open (aria-expanded), and closes on
// Escape, on a press elsewhere, and when the page changes. Hover still opens
// the menus on devices with a mouse.
//
// The styles are in this file, not in the CSS tab, so the fix is one paste
// and can't be half installed. Version 1 needed a CSS paste as well; without
// it the buttons showed as grey boxes and iPhone menus stayed open.

// Touch screens, where a tap leaves things "hovered".
const TOUCH = "(hover: none), (pointer: coarse)";

const STYLES = `
/* The button laid over each top bar heading. */
.top-menu .menu-item {
  position: relative;
}

.top-menu .menu-item > .npn-menu-toggle {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  min-width: 0;
  min-height: 0;
  margin: 0;
  padding: 0;
  border: 0;
  border-radius: 0;
  background: transparent;
  box-shadow: none;
  color: inherit;
  font: inherit;
  appearance: none;
  -webkit-appearance: none;
  -webkit-tap-highlight-color: transparent;
  cursor: pointer;
  z-index: 1;
}

.top-menu .menu-item > .npn-menu-toggle:focus-visible {
  outline: 2px solid var(--tertiary);
  outline-offset: -2px;
}

/* A menu opened by a tap, a click or the keyboard. */
.top-menu .menu-item.npn-menu-open .d-header-dropdown {
  display: block;
  top: 40px;
  left: 0;
  z-index: 1001;
}

/* On touch screens a tap leaves the heading "hovered", so a menu would stay
   open after it was tapped closed, and iPhone Safari would spend the first
   tap on showing the hover. There, only the button opens a menu. */
@media ${TOUCH} {
  .top-menu
    .menu-item:not(.npn-menu-open):is(:hover, :active, :focus)
    .d-header-dropdown {
    display: none;
  }
}

/* On phones the NPN logo was cut off on the right. The "global" component
   caps it at 8em (about 119px), but the header buttons leave it only about
   105px. Let the logo shrink to the space it has, keeping its shape. */
@media (width < 40rem) {
  .d-header .title #site-logo {
    max-width: min(8em, 100%);
    object-fit: contain;
    object-position: left center;
  }
}
`;

export default apiInitializer((api) => {
  // Wait while the forum still runs the old component 342.
  if (document.querySelector('[data-theme-id="342"]')) {
    return;
  }

  const OPEN = "npn-menu-open";
  const ITEM = ".top-menu .menu-item";

  if (!document.getElementById("npn-menu-fix-styles")) {
    const style = document.createElement("style");
    style.id = "npn-menu-fix-styles";
    style.textContent = STYLES;
    document.head.append(style);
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
      // If the styles above ever fail to apply, a grey button beside each
      // heading, or one stretched over the whole bar, is worse than no fix,
      // so take it out again.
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