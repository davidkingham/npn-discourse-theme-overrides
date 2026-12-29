import { apiInitializer } from "discourse/lib/api";
// "optional" means that a later Discourse without this file gives an empty
// object here. Without it, the missing file would stop this whole component.
import * as spriteLoader from "discourse/lib/svg-sprite-loader" with { discourseImport: "optional" };

const WAIT = 3000;
const MAX_CHECKS = 10;
const MAX_RETRIES = 2;

// All icons come in one file. Discourse asks for it once, so when that fails,
// the page has no icons until the next reload. This asks again, up to two times.
// It does nothing while the first try is still running, or once the icons are in.
export default apiInitializer((api) => {
  const path = api.container.lookup("service:session").svgSpritePath;
  if (!path || !spriteLoader.loadSprites) {
    return;
  }

  const iconsAreIn = () =>
    !!document.querySelector("#svg-sprites .fontawesome symbol");

  // Discourse takes the script tag away when the file fails, and keeps it while
  // it loads and after it worked. So no tag and no icons means that it failed.
  const stillLoading = () =>
    !!document.querySelector('script[src*="/svg-sprite/"]');

  let checks = 0;
  let retries = 0;

  const check = async () => {
    checks++;
    if (iconsAreIn()) {
      return;
    }

    if (!stillLoading()) {
      retries++;
      try {
        await spriteLoader.loadSprites(path, "fontawesome");
        return;
      } catch {
        // It failed again. The next check may try once more.
      }
    }

    // The limit on checks also ends this when the file arrives broken: then the
    // tag stays, but there are never any icons.
    if (checks < MAX_CHECKS && retries < MAX_RETRIES) {
      setTimeout(check, WAIT);
    }
  };

  setTimeout(check, WAIT);
});
