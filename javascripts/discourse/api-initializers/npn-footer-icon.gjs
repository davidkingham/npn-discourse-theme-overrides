import { apiInitializer } from "discourse/lib/api";

// The footer's Instagram icon was an empty space. The Easy Footer component's
// setting asks for "fal-instagram", the thin style, and Font Awesome has company
// logos in one style only, "fab-instagram". So this draws that one instead.
// Its color is in moved/330-new-global-merge.scss.
export default apiInitializer((api) => {
  api.replaceIcon("fal-instagram", "fab-instagram");
});
