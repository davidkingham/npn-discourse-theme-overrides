import { apiInitializer } from "discourse/lib/api";

// Two repairs for the icons of a member's other names, like Instagram, which the component
// normalized-profile-links puts below their name.
//
// 1. Each member's page shows that member's names. The component hands over the same list
//    of links for everyone and only changes what's in it. Without this, someone who went
//    from one member's page to another's saw the first member's names on both.
//
// 2. A web address with a slash after the name, like https://www.instagram.com/name/ or
//    https://www.instagram.com/name/?hl=en, makes a link that works. So does a flickr
//    address with a number for a name, like https://www.flickr.com/photos/12345678@N00/.
//
// WHEN THIS CAN GO: once the component does both itself, in its services/links-settings.
// To check, take this file out on a test copy, open the page of a member with an Instagram
// name, and go from there to another member's page without loading the forum again.
// Then try the three addresses above.
export default apiInitializer((api) => {
  api.modifyClass(
    "service:links-settings",
    (Superclass) =>
      class extends Superclass {
        fieldOptions() {
          return super.fieldOptions(...arguments)?.map((link) => ({ ...link }));
        }

        normalizeUsername(value) {
          const name = value
            ?.trim()
            .replace(/(profile\.php\?id=\d+)?\/*([?#&].*)?$/, "$1");
          return (
            name?.match(/\d+@N\d\d$/)?.[0] ?? super.normalizeUsername(name)
          );
        }
      }
  );
});
