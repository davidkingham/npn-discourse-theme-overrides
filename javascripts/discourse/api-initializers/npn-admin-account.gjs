import { apiInitializer } from "discourse/lib/api";
import oldComponentIsOn from "../lib/old-component";

// Marks the page while you're signed in as the site's own admin account. Its
// username is in the setting admin_account, and without one this does nothing. The
// red warnings themselves are in stylesheets/admin-account.scss.
export default apiInitializer((api) => {
  if (oldComponentIsOn(341)) {
    return;
  }

  const account = settings.admin_account?.trim().toLowerCase();
  const username = api.getCurrentUser()?.username?.toLowerCase();

  if (account && username === account) {
    document.documentElement.classList.add("npn-admin-account");
  }
});
