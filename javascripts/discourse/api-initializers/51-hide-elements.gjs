import { apiInitializer } from "discourse/lib/api";

export default apiInitializer("1.9.0", (api) => {
  // Wait while the forum still runs the old component 51.
  if (document.querySelector('[data-theme-id="51"]')) {
    return;
  }

  const currentUser = api.getCurrentUser();
  if (currentUser?.admin) {
    document.body.classList.add("admin");
  }
});