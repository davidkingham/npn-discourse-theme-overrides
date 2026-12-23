import { apiInitializer } from "discourse/lib/api";
// "optional" as in npn-icon-retry.gjs: without this file the rest still works.
import * as topicModel from "discourse/models/topic" with {
  discourseImport: "optional",
};
import { i18n } from "discourse-i18n";
import {
  ask,
  findSentPost,
  hasWords,
  readPost,
  sameTags,
  sameWords,
} from "../lib/look-on-the-forum";
import noticeADrop, { isDrop } from "../lib/notice-a-drop";

// Keeps what a member wrote when the connection drops just as they press Reply.
//
// Without this, Discourse's box shrinks to a bar that says "Saving" and stays so for
// good, and the last words can be lost. With it, the box opens again with the words and
// a message that says what to do. The same goes for a new topic, a private message and
// an edit, since they're all sent from that box.
//
// It can't always be known whether the words reached the forum before the connection
// dropped. So when the member presses the button again, this looks first. If the post
// is there, the box closes as if nothing had happened, and nothing is posted twice.
//
// WHEN THIS CAN GO: once Discourse opens the box by itself. To see that, take this file
// out on a test copy, turn the network off, and press Reply. Reported, among others, at
// https://meta.discourse.org/t/299494 and still so in Discourse's code of December 23,
// 2026: lib/ajax.ts leaves a request that got no answer waiting, and adapters/post.js
// doesn't ask it not to. If Discourse mends it first, or changes the parts used here,
// the box goes on as Discourse has it.
//
// WHAT IT DOESN'T COVER: people who may change only the tags of someone else's topic, and
// the category of a shared draft. Discourse sends those in another way.
export default apiInitializer((api) => {
  const composer = api.container.lookup("service:composer");
  const appEvents = api.container.lookup("service:app-events");
  const username = api.getCurrentUser()?.username;
  if (!composer || !username) {
    return;
  }

  // What was sent and got no answer. A reload forgets it. The words then come back from
  // the draft, if there was a connection to save one.
  const waiting = new Map();

  // Discourse removes a draft when its post is done or the member throws it away. What
  // the member writes there afterwards is something new.
  api.onAppEvent("draft:destroyed", (key) => waiting.delete(key));

  // Only what the box sends. Changing a title above a topic, for example, isn't.
  const isFromBox = () => composer.model?.composeState === "saving";

  // Discourse shows the words of an error in this form in its own message window.
  const say = (words) => ({
    jqXHR: {
      status: 0,
      responseJSON: { errors: [words], skip_error_prefix: true },
    },
  });
  const sayDropped = () =>
    say(
      i18n(themePrefix("dropped_connection.try_again"), {
        button: i18n(composer.saveLabel || "composer.reply"),
      })
    );

  // Whether the member sends exactly what they sent before: the same words, title,
  // category, tags, recipients and so on. What Discourse measures by itself is left out.
  const choices = (args) =>
    JSON.stringify({
      ...args,
      typing_duration_msecs: null,
      composer_open_duration_msecs: null,
      image_sizes: null,
    });
  const isSameSending = (one, other) => choices(one) === choices(other);

  // Waits a few seconds, or less if the browser says that the connection is back.
  const pause = (seconds) =>
    new Promise((resolve) => {
      const done = () => {
        clearTimeout(timer);
        window.removeEventListener("online", done);
        resolve();
      };
      const timer = setTimeout(done, seconds * 1000);
      window.addEventListener("online", done);
    });

  // Saves the words as a draft once the forum answers again, so that they survive a
  // reload. Not if they're posted already: the box would then come back with them. (If
  // the member types on, Discourse saves a draft all the same.) This stops when the box
  // is closed, or when the words were sent after all.
  async function saveDraftWhenBack(key, sent, isPosted) {
    const box = composer.model;
    if (sent.watchedBox === box) {
      return;
    }
    sent.watchedBox = box;

    // saveDraft() gives nothing back when it fails, so this tries it a few times.
    let saves = 3;
    let seconds = 3;
    while (saves && waiting.get(key) === sent && composer.model === box) {
      await pause(seconds);
      seconds = Math.min(seconds * 2, 30);
      if (isFromBox()) {
        continue;
      }

      try {
        if ((await isPosted()) || composer.model !== box) {
          break;
        }
        saves--;
        if (await box.saveDraft()) {
          break;
        }
      } catch (error) {
        if (!isDrop(error)) {
          break;
        }
      }
    }

    if (sent.watchedBox === box) {
      sent.watchedBox = null;
    }
  }

  // The post is there, and only the forum's answer got lost. This gives Discourse the
  // answer that it missed.
  async function finish(key, post, sent, args) {
    // The member changed something in the meantime. Sending it would post nearly the
    // same thing twice, so the member decides.
    const isUnchanged = sent.tries
      .filter(({ raw }) => hasWords(post, raw))
      .every((each) => isSameSending(each, args));
    if (!isUnchanged) {
      waiting.delete(key);
      throw say(i18n(themePrefix("dropped_connection.already_posted")));
    }

    // A draft of the same words would bring the box back later, so it goes. One with
    // other words, from another window, stays.
    try {
      const { draft, draft_sequence } = await ask(`/drafts/${key}.json`);
      post.draft_sequence = draft_sequence;
      if (draft && sameWords(JSON.parse(draft).reply, args.raw)) {
        const data = { sequence: draft_sequence };
        await ask(`/drafts/${key}.json`, { type: "DELETE", data });
      }
    } catch (error) {
      if (isDrop(error)) {
        throw sayDropped();
      }
    }

    waiting.delete(key);
    return {
      payload: post,
      responseJson: { action: "create_post", success: true, post },
      target: null,
    };
  }

  // A reply, a new topic or a private message.
  async function create(send, args) {
    const key = args.draft_key;
    const earlier = waiting.get(key);
    let post;

    if (earlier) {
      try {
        post = await findSentPost(earlier, username);
      } catch (error) {
        if (isDrop(error)) {
          throw sayDropped();
        }
        // The forum answered with something else. Then the words are simply sent.
      }
      if (post) {
        return finish(key, post, earlier, args);
      }
    }

    const sent = earlier || {
      firstTry: Date.now(),
      topicId: args.topic_id,
      isMessage: args.archetype === "private_message",
      tries: [],
    };
    sent.tries.push(args);

    try {
      const result = await noticeADrop(send, "POST", "/posts");
      waiting.delete(key);
      return result;
    } catch (error) {
      if (isDrop(error)) {
        waiting.set(key, sent);
        appEvents.trigger("npn:sending-dropped", key);
        saveDraftWhenBack(key, sent, () => findSentPost(sent, username));
        throw sayDropped();
      }

      // A slow forum can still be busy with the first try when the second one comes. It
      // then says that the words are "too similar to what you recently posted". (It doesn't
      // check that for staff.)
      post = earlier && (await findSentPost(sent, username).catch(() => {}));
      if (post) {
        return finish(key, post, sent, args);
      }
      throw error;
    }
  }

  // An edit can safely be sent twice. But if the first try got through, Discourse sees
  // that the post isn't what the member started from, and blames another member for it.
  // "resend" gets the post as it is now, and gives back a new try if the change is the
  // member's own.
  async function edit(post, sent, send, path, resend) {
    const key = `edit-${post.id}`;
    waiting.set(key, sent);

    try {
      return await noticeADrop(send, "PUT", path);
    } catch (error) {
      if (isDrop(error)) {
        sent.hasDropped = true;
        const { reply, title, draftKey } = composer.model;
        appEvents.trigger("npn:sending-dropped", draftKey);
        saveDraftWhenBack(key, sent, async () => {
          const now = await readPost(post);
          return (
            sameWords(now.text, reply) &&
            (!now.title || sameWords(now.title, title))
          );
        });
        throw sayDropped();
      }

      if (error?.jqXHR?.status === 409 && sent.hasDropped && resend) {
        const again = resend(await readPost(post).catch(() => ({})));
        if (again) {
          return edit(post, sent, again, path);
        }
      }
      throw error;
    }
  }

  const editOf = (post) =>
    waiting.get(`edit-${post.id}`) || { texts: [], titles: [], tags: [] };

  api.modifyClass(
    "adapter:post",
    (Superclass) =>
      class extends Superclass {
        createRecord(store, type, args) {
          const send = () => super.createRecord(...arguments);
          // A copy, because Discourse adds to it while sending.
          return isFromBox() && args.draft_key
            ? create(send, { ...args })
            : send();
        }

        async update(store, type, id, attrs) {
          const post = composer.model?.post;
          if (!isFromBox() || post?.id !== id) {
            return super.update(...arguments);
          }

          const sent = editOf(post);
          sent.texts.push(attrs.raw);
          const send = (changes) => () =>
            super.update(store, type, id, { ...attrs, ...changes });

          const result = await edit(
            post,
            sent,
            send(),
            `/posts/${id}`,
            ({ text }) =>
              sent.texts.some((each) => sameWords(each, text)) &&
              send({ original_text: text })
          );
          waiting.delete(`edit-${id}`);
          return result;
        }
      }
  );

  // An edit of a topic's first post sends the title, category and tags before the words.
  const Topic = topicModel.default;
  const updateTopic = Topic?.update;
  if (!updateTopic) {
    return;
  }

  Topic.update = async function (topic, props, ...others) {
    const post = composer.model?.post;
    if (!isFromBox() || !post || topic !== composer.model.topic) {
      return updateTopic.call(this, topic, props, ...others);
    }

    const sent = editOf(post);
    sent.titles.push(props.title);
    sent.tags.push(props.tags);
    const send = (changes) => () =>
      updateTopic.call(this, topic, { ...props, ...changes }, ...others);

    return edit(post, sent, send(), "/t/", ({ title, tags }) => {
      const isKnownTitle = [props.original_title, ...sent.titles].some((each) =>
        sameWords(each, title)
      );
      const areKnownTags = [props.original_tags, ...sent.tags].some((each) =>
        sameTags(each, tags)
      );
      return (
        isKnownTitle &&
        areKnownTags &&
        send({ original_title: title, original_tags: tags })
      );
    });
  };
});
