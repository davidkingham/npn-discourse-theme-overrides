import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import DMenu from "discourse/float-kit/components/d-menu";
import { ajax } from "discourse/lib/ajax";
import { wantsNewWindow } from "discourse/lib/intercept-click";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

const CHOICES = [
  { key: "image", icon: "fal-comment-pen", href: "/submit?type=image" },
  { key: "project", icon: "fal-images", href: "/submit?type=project" },
  {
    key: "weekly_challenge",
    icon: "fal-calendar-week",
    href: "/submit?type=weekly_challenge",
  },
  {
    key: "discussion",
    icon: "fal-comments",
    href: "/new-topic?category=discussions",
  },
];

// What a second click lands on: the button, or on phones the dimmed page that
// has come up over it. A click there closes the menu.
const CLOSERS =
  ".npn-create-post-trigger, .npn-create-post-content + .d-modal__backdrop";

// Clicks or taps in quick succession count as one, so a double click leaves the
// menu open. A second click after a moment still closes it. Two clocks tell: when
// the person pressed, since a slow phone can get around to the second click late,
// and when the page got to it, since someone may press again after a longer wait
// while the page is busy. Each is only compared with itself.
const ignoreRepeatedClicks = modifier(() => {
  let lastPressed = -Infinity;
  let lastSeen = -Infinity;

  const onClick = (event) => {
    if (event.target.closest?.(CLOSERS)) {
      const pressed = event.timeStamp;
      const seen = performance.now();
      if (pressed - lastPressed < 500 || seen - lastSeen < 500) {
        event.stopPropagation();
      }
      lastPressed = pressed;
      lastSeen = seen;
    }
  };

  document.addEventListener("click", onClick, true);
  return () => document.removeEventListener("click", onClick, true);
});

const text = (key, options) => i18n(themePrefix(`create_post.${key}`), options);

// Create Post in the header. Discourse's own DMenu does the opening, closing,
// keyboard and placing, and turns it into a sheet on phones. Three of its
// options keep it under the button in a short window, where it scrolls:
// constrainHeightToViewport, crossAxisShift and visibilityOptimizer. Autofocus
// starts the keyboard on the first choice, which is its only way into the sheet.
export default class NpnCreatePost extends Component {
  @service currentUser;

  // This week's challenge in a line, or null for the plain description.
  @tracked thisWeek = null;

  // The submissions plugin's own answer, so nobody gets a button that leads to
  // a closed form.
  get canPost() {
    return !!this.currentUser?.can_npn_submit;
  }

  get choices() {
    return CHOICES.map((choice) => ({
      ...choice,
      title: text(`${choice.key}.title`),
      about:
        (choice.key === "weekly_challenge" && this.thisWeek) ||
        text(`${choice.key}.about`),
    }));
  }

  // Decoration only: if this fails, the plain description stays. DMenu waits for
  // what onShow returns before it opens, so this returns nothing.
  @action
  loadThisWeek() {
    ajax("/npn-submissions/weekly-challenge")
      .then(({ challenge, between_challenges }) => {
        if (between_challenges) {
          this.thisWeek = text("weekly_challenge.none");
        } else {
          this.thisWeek = challenge?.title
            ? text("weekly_challenge.this_week", { title: challenge.title })
            : null;
        }
      })
      .catch(() => (this.thisWeek = null));
  }

  // Focus belongs to the form or the composer that opens next.
  @action
  choose(menu, event) {
    if (!wantsNewWindow(event)) {
      menu.close({ focusTrigger: false });
    }
  }

  <template>
    {{#if this.canPost}}
      <DMenu
        @ariaLabel={{text "button"}}
        @autofocus={{true}}
        @constrainHeightToViewport={{true}}
        @crossAxisShift={{false}}
        @icon="fal-plus"
        @identifier="npn-create-post"
        @label={{text "button"}}
        @modalForMobile={{true}}
        @onShow={{this.loadThisWeek}}
        @visibilityOptimizer="none"
        {{ignoreRepeatedClicks}}
      >
        <:trigger>{{dIcon "fal-chevron-down"}}</:trigger>
        <:content as |menu|>
          <ul class="npn-create-post">
            {{#each this.choices key="key" as |choice|}}
              <li>
                <a
                  class="npn-create-post__choice"
                  href={{choice.href}}
                  {{on "click" (fn this.choose menu)}}
                >
                  <span class="npn-create-post__icon">{{dIcon
                      choice.icon
                    }}</span>
                  <span class="npn-create-post__text">
                    <span class="npn-create-post__title">{{choice.title}}</span>
                    <span class="npn-create-post__about">{{choice.about}}</span>
                  </span>
                </a>
              </li>
            {{/each}}
          </ul>
        </:content>
      </DMenu>
    {{/if}}
  </template>
}
