import { apiInitializer } from "discourse/lib/api";
 
export default apiInitializer((api) => {
  // Wait while the forum still runs the old component 341.
  if (document.querySelector('[data-theme-id="341"]')) {
    return;
  }

  const user = api.getCurrentUser();
  if (user?.username?.toLowerCase() === settings.admin_account.trim().toLowerCase()) {
    document.documentElement.classList.add("npn-admin-account");
  }
});
 