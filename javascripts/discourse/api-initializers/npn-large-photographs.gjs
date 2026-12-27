import bodyClass from "discourse/helpers/body-class";
import { apiInitializer } from "discourse/lib/api";

// Shows a photograph larger in the first post of a topic when there's room for it.
// Discourse draws every photograph about 670 pixels wide and 500 tall at most, also
// on a wide monitor. Here one can grow to 1,000 wide and 900 tall, as long as all of
// it fits in the window. The styles are in stylesheets/large-photographs.scss.
//
// Discourse has three copies of each photograph, and tells the browser which to take
// for a normal screen and which for a sharper one. That goes wrong once the
// photograph is drawn larger, because the browser would stretch the small copy. So
// this tells it how wide each copy is, and how wide the photograph will be, and the
// browser picks. In a smaller window and on a phone it picks the copy it always did.

const LARGEST_WIDTH = 1000;
const LARGEST_HEIGHT = 900;

// What has to stay free above and below, so the whole photograph can be seen.
const AROUND_IT = "190px";

// The same window as in large-photographs.scss.
const WIDE_WINDOW = "(min-width: 1680px) and (min-height: 760px)";

// Discourse's own largest. The words of a post are about as wide.
const USUAL_WIDTH = 690;
const USUAL_HEIGHT = 500;

const largestWidth = (ratio) => Math.min(LARGEST_WIDTH, LARGEST_HEIGHT * ratio);

// Quotes, a link's picture, photographs side by side and the small ones at the top of
// a project stay as they are.
const LEFT_ALONE = [
  "aside",
  "blockquote",
  "table",
  ".d-image-grid",
  ".npn-project-overview-grid",
  ".npn-project-hang",
  ".npn-project-access-card",
].join();

// The photographs of a post that can grow, each with the size of its original, which
// Discourse writes as "1600×1067".
function photographsIn(post) {
  return [...post.querySelectorAll(".lightbox-wrapper")]
    .filter((wrapper) => !wrapper.closest(LEFT_ALONE))
    .map((wrapper) => {
      const size = wrapper
        .querySelector(".informations")
        ?.textContent.match(/^(\d+)×(\d+)/);
      return { wrapper, width: Number(size?.[1]), height: Number(size?.[2]) };
    })
    .filter(({ width, height }) => width && height)
    .filter((photograph) => !madeSmaller(photograph) && !cutOff(photograph));
}

// Discourse shows only the top of a very tall picture, like a long screenshot. The
// sizes here are for a whole photograph, so that one stays as it is.
function cutOff({ wrapper, width, height }) {
  const img = wrapper.querySelector("img");
  const shown = img?.getAttribute("width") / img?.getAttribute("height");

  return shown > (width / height) * 1.5;
}

// Did the writer make this one smaller? Under a photograph, the box they write in
// offers 75% and 50%, and it should stay the size they chose.
function madeSmaller({ wrapper, width, height }) {
  const usual = Math.min(width, USUAL_WIDTH, (USUAL_HEIGHT * width) / height);
  const chosen = Number(wrapper.querySelector("img")?.getAttribute("width"));

  return chosen < usual * 0.8;
}

const isWide = ({ width, height }) =>
  Math.min(width, largestWidth(width / height)) > USUAL_WIDTH;

// Does this topic have a photograph that needs more room than the words? Then the
// timeline at the right has to make room for it. Someone who opens a topic at its last
// reply doesn't have the first post on the page yet. Then this goes by the topic's
// main photograph, so the timeline is in its place from the start.
function needsRoom(topic) {
  if (!topic || topic.isPrivateMessage) {
    return false;
  }

  const first = topic.postStream?.posts?.find((p) => p.post_number === 1);

  if (first) {
    const { body } = new DOMParser().parseFromString(
      first.cooked ?? "",
      "text/html"
    );
    return photographsIn(body).some(isWide);
  }

  const main = topic.thumbnails?.[0];
  return main ? isWide(main) : false;
}

// The copies of a photograph and how wide each of them is, in pixels. Discourse
// writes "address, address 1.5x, address 2x". When the photograph itself is smaller
// than a copy would be, the address is the photograph's own.
function copiesOf(img, original) {
  const width = Number(img.getAttribute("width"));

  if (!img.hasAttribute("srcset")) {
    const own = img.closest("a.lightbox").getAttribute("href");
    return img.getAttribute("src") === own
      ? [{ address: own, width: original }]
      : [];
  }

  return img
    .getAttribute("srcset")
    .split(/,\s+/)
    .map((copy) => {
      const [address, times] = copy.trim().split(/\s+/);
      return {
        address,
        width: Math.min(Math.floor(width * (parseFloat(times) || 1)), original),
      };
    });
}

function enlarge({ wrapper, width: originalWidth, height: originalHeight }) {
  const img = wrapper.querySelector("a.lightbox > img");
  const width = Number(img?.getAttribute("width"));
  const copies = width ? copiesOf(img, originalWidth) : [];

  if (!copies.length) {
    return;
  }

  // Never larger than its largest copy, so a small photograph doesn't get blurry.
  const ratio = originalWidth / originalHeight;
  const sharpest = Math.max(...copies.map((copy) => copy.width));
  const largest = Math.floor(Math.min(largestWidth(ratio), sharpest));
  const drawn = `min(${largest}px, (100vh - ${AROUND_IT}) * ${ratio.toFixed(4)})`;

  wrapper.classList.add("npn-large-photograph");
  wrapper.style.setProperty("--npn-photograph-width", drawn);

  if (img.hasAttribute("srcset")) {
    img.sizes = `${WIDE_WINDOW} ${drawn}, ${width}px`;
    img.srcset = copies
      .map((copy) => `${copy.address} ${copy.width}w`)
      .join(", ");
  }
}

export default apiInitializer((api) => {
  api.decorateCookedElement(
    (element, helper) => {
      const post = helper?.getModel?.();

      if (post?.post_number === 1 && !post.topic?.isPrivateMessage) {
        photographsIn(element).forEach(enlarge);
      }
    },
    { onlyStream: true }
  );

  // A mark on the page, for the styles that move the timeline.
  api.renderInOutlet(
    "topic-navigation",
    <template>
      {{#if (needsRoom @outletArgs.topic)}}
        {{bodyClass "npn-wide-photograph"}}
      {{/if}}
    </template>
  );
});
