import Component from "@glimmer/component";
import { action } from "@ember/object";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import { run, schedule } from "@ember/runloop";
import { service } from "@ember/service";
import { apiInitializer } from "discourse/lib/api";

// Brings people back to the photograph they opened when they go Back to a list
// of photographs. Without this, a phone starts the list at the top again.
//
// The Topic List Thumbnails component works out how tall such a list is from one
// measured width, and all the lists on a page share it. On the way back from a
// topic, the list arrives first. Then the Suggested list under the topic goes
// away, and clears the width. So the list that just arrived loses its height for
// a moment, and the browser jumps to the top of a page that's suddenly short.
//
// This puts the width back, and then goes to the place in the list. Both happen
// before the browser draws anything, so nothing is seen to move.
//
// WHEN THIS CAN GO: once a list that goes away in Topic List Thumbnails leaves the
// width alone that another list still uses. That's attachResizeObserver in its
// masonry styles. To check, take this file out on a test copy, open a topic from far
// down Latest at the width of a phone, and go Back.

const LIST = ".topic-list.topic-thumbnails-masonry";
const PLACE = Symbol("npn-list-place");

const topOf = (element) => element.getBoundingClientRect().top;
const widthOf = (element) => element.getBoundingClientRect().width;
const rowOf = (list, id) =>
  list.querySelector(`.topic-list-item[data-topic-id="${id}"]`);

// An update of Discourse or of the thumbnails may change something that's used
// here. An error could then keep people from leaving a list, so this lets it
// pass, and the forum does what it would do without this file.
const carefully = (work) => {
  try {
    work();
  } catch (error) {
    // eslint-disable-next-line no-console
    console.warn("[NPN] Couldn't keep the place in the list.", error);
  }
};

function goTo(place, list) {
  window.scrollTo({ top: place.scrollTop, behavior: "instant" });

  const row = place.id && rowOf(list, place.id);
  if (!row) {
    return;
  }

  // The same distance from the top is another photograph after the phone was
  // turned, or when new ones came in above. Then this goes to the one that was
  // opened. If that one moved up, it got a reply and is near the top now. People
  // want to go on from where they were in the list, so this stays there.
  const movedDown = topOf(row) - place.top;
  if (Math.abs(widthOf(list) - place.width) > 1) {
    row.scrollIntoView({ block: "center", behavior: "instant" });
  } else if (movedDown > 1) {
    window.scrollBy({ top: movedDown, behavior: "instant" });
  }
}

// Sits unseen in every list, to notice when the list arrives.
class ListArrived extends Component {
  @service historyStore;
  @service topicThumbnails;

  @action
  arrived(element) {
    const list = element.closest(LIST);
    if (list) {
      schedule("afterRender", () => carefully(() => this.restore(list)));
    }
  }

  restore(list) {
    // Ember has drawn the list by the time run is through, now with its height.
    run(() => {
      this.topicThumbnails.masonryContainerWidth ||= widthOf(list);
    });

    // Only a page that people come back to has a place. It's used once.
    const place = this.historyStore.get(PLACE);
    if (place) {
      this.historyStore.delete(PLACE);
      goTo(place, list);
    }
  }

  <template>
    <tfoot hidden {{didInsert this.arrived}}></tfoot>
  </template>
}

export default apiInitializer((api) => {
  const historyStore = api.container.lookup("service:history-store");
  const router = api.container.lookup("service:router");

  if (!api.container.lookup("service:topic-thumbnails")) {
    return;
  }

  const remember = ({ from, to }) => {
    const list = document.querySelector(LIST);
    // Topics find their own place, so the Suggested list under one is left out.
    if (!list || from?.name.startsWith("topic.")) {
      return;
    }

    const id = to?.name.startsWith("topic.") && to.parent.params.id;
    const row = id && rowOf(list, id);

    // Discourse keeps this with the page that people are leaving, and has it
    // again when they come back to it.
    historyStore.set(PLACE, {
      scrollTop: document.scrollingElement.scrollTop,
      width: widthOf(list),
      ...(row && { id, top: topOf(row) }),
    });
  };

  router.on("routeWillChange", (transition) =>
    carefully(() => remember(transition))
  );

  api.renderInOutlet("after-topic-list-body", ListArrived);
});
