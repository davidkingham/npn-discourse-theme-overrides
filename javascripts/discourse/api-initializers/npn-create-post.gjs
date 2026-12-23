import { apiInitializer } from "discourse/lib/api";
import NpnCreatePost from "../components/npn-create-post.gjs";

export default apiInitializer((api) => {
  if (settings.create_post_menu) {
    api.headerButtons.add("npn-create-post", NpnCreatePost);
  }
});
