import { apiInitializer } from "discourse/lib/api";

export default apiInitializer("1.9.0", (api) => {
  const currentUser = api.getCurrentUser();
  if (currentUser?.admin) {
    document.body.classList.add("admin");
  }
});