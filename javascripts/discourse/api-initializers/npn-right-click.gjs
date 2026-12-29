import { apiInitializer } from "discourse/lib/api";
import oldComponentIsOn from "../lib/old-component";

// No right-click menu on photographs in posts, or in the full-size viewer
// (".pswp"). This is for everyone. It makes copying harder and can't prevent it.
export default apiInitializer(() => {
  if (oldComponentIsOn(36)) {
    return;
  }

  document.addEventListener("contextmenu", (event) => {
    const photo = event.target.closest?.("img");

    if (photo?.closest(".cooked, .lightbox, .pswp")) {
      event.preventDefault();
    }
  });
});
