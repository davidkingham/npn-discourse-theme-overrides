import { ajax } from "discourse/lib/ajax";

// Asks the forum what it already has. Used after a connection dropped, when nobody
// can tell whether the words got there.

// Words are compared without spaces, line breaks and capitals. The forum tidies those,
// for example by starting a title with a capital.
export function sameWords(one, other) {
  const tidy = (text) => (text || "").replace(/\s+/g, "").toLowerCase();
  return tidy(one) === tidy(other);
}

export function sameTags(some, others) {
  const names = (tags) => (tags || []).map((tag) => tag.name ?? tag).sort();
  return names(some).join() === names(others).join();
}

// Whether a post has the words that were sent. When a reply starts with a quote of the
// whole post right above it, the forum takes that quote out by itself.
export function hasWords(post, sentWords) {
  const withoutQuote = sentWords.replace(/^\s*\[quote[^]+\[\/quote\]/i, "");
  return sameWords(post.raw, sentWords) || sameWords(post.raw, withoutQuote);
}

// "ignoreUnsent" makes the request fail when there's no connection. Otherwise it would
// never end, which is the very fault that this repairs. "timeout" does the same for a
// connection that is too weak to answer.
export function ask(path, options) {
  return ajax(path, { ignoreUnsent: false, timeout: 15000, ...options });
}

// Finds the post that was sent when the connection dropped, or nothing. A member can
// write "Thank you!" twice in one topic, so an older post with the same words doesn't
// count. The clock of a phone or computer can be wrong, so the forum's own clock, which
// comes with every answer, corrects it.
//
// A post that waits for a moderator isn't in these lists, so it isn't found. The member
// then sends it again. Within five minutes the forum refuses the same words, and after
// that the moderator sees them twice.
export async function findSentPost(sent, username) {
  const name = encodeURIComponent(username);
  const readTopic = (id, end = "") =>
    ask(`/t/${id}${end}.json`, {
      data: { include_raw: true, username_filters: username },
      returnXHR: true,
    });

  let clock = 0;
  const readClock = ({ xhr }) => {
    const forumTime = Date.parse(xhr.getResponseHeader("Date"));
    clock = forumTime ? forumTime - Date.now() : 0;
  };
  const isNew = ({ created_at }) =>
    Date.parse(created_at) > sent.firstTry + clock - 10000;
  const isSent = (post) =>
    post.username === username &&
    isNew(post) &&
    sent.tries.some(({ raw }) => hasWords(post, raw));

  if (sent.topicId) {
    // The high number asks for the end of the topic.
    const answer = await readTopic(sent.topicId, "/999999");
    readClock(answer);
    return answer.result.post_stream.posts.find(isSent);
  }

  // A new topic or message has no number yet, so look at the member's newest ones.
  const list = sent.isMessage ? "private-messages-sent" : "created-by";
  const answer = await ask(`/topics/${list}/${name}.json`, {
    data: { order: "created" },
    returnXHR: true,
  });
  readClock(answer);

  for (const topic of answer.result.topic_list.topics.filter(isNew)) {
    const { result } = await readTopic(topic.id);
    const post = result.post_stream.posts.find(
      (each) => each.post_number === 1 && isSent(each)
    );
    if (post) {
      return post;
    }
  }
}

// Reads a post that is being edited, as the forum has it now. The first post of a
// topic has the title and the tags too.
export async function readPost(post) {
  if (post.post_number !== 1) {
    const { raw } = await ask(`/posts/${post.id}.json`);
    return { text: raw };
  }

  const topic = await ask(`/t/${post.topic_id}/1.json`, {
    data: { include_raw: true },
  });
  const first = topic.post_stream.posts.find((each) => each.id === post.id);
  return { text: first?.raw, title: topic.title, tags: topic.tags || [] };
}
