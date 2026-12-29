import { apiInitializer } from "discourse/lib/api";
import NpnCreatePost from "../components/npn-create-post.gjs";

// Puts the Create Post button in the header while the setting create_post_menu is
// on. The button and its menu are in components/npn-create-post.gjs, and their looks
// in stylesheets/create-post.scss.
export default apiInitializer((api) => {
  if (settings.create_post_menu) {
    api.headerButtons.add("npn-create-post", NpnCreatePost);
  }
});
