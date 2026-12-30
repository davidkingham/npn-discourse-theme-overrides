# NPN's own styles

This is the look of the [Nature Photographers Network forum](https://community.naturephotographers.network),
and a few small scripts. On the forum it's a theme component named **zz NPN Styles**.
The name matters: Discourse loads components in the order of the alphabet, and this
one has to come last, because many of its rules change what another component does.

The forum's other parts, like the menu bar, the footer and the rows of photographs,
are components of their own. This one only adjusts them.

## Where to find things

Each file says at the top what's in it, and each group of rules has a comment that
says what it does and where you see it. A few end with "Not seen during the cleanup of
December 2026". Discourse still has the part that they're for, but it didn't come up
on the copy of the forum, so I couldn't prove that they're needed or not.

**The styles** are in `stylesheets/`:

| File | What it's for |
|--|--|
| `text-size.scss` | How large the words are, on phones and computers. Start here to make everything larger or smaller. |
| `header.scss` | The menu bar, the logo, the icons at the top right |
| `create-post.scss` | The Create Post button and its menu |
| `sidebar.scss` | The list at the left |
| `footer.scss` | The bottom of every page |
| `banner.scss` | The site banner, when there is one |
| `buttons-and-fields.scss` | Buttons, text fields, notices |
| `topic-lists.scss` | Lists of topics and photographs, and the marks for new and unread |
| `categories.scss` | The pages of categories and tags |
| `topics.scss` | Posts and what's around them |
| `green-words.scss` | Green words, which are pale grey in dark mode |
| `large-photographs.scss` | The larger photograph in the first post of a topic, in a wide window |
| `photo-viewer.scss` | Photographs at full size |
| `editor.scss` | Where you write |
| `notifications.scss` | The lists behind your photo |
| `cards-and-groups.scss` | The card of a member or group, and the pages of groups |
| `special-pages.scss` | The page where the app asks for access, the page about joining, and what some people don't get to see |
| `admin-account.scss` | The red warning for the site's own admin account |

`common/common.scss` loads them all. A new file has to be added there.

**The colors** that have a name of their own are in `common/color_definitions.scss`.
The rest come from the forum's color settings for light and dark mode.

**The scripts** are in `javascripts/discourse/api-initializers/`:

| File | What it does |
|--|--|
| `npn-create-post.gjs` | Puts Create Post in the header. The button itself is in `components/`. |
| `npn-menu-bar.gjs` | Opens the menus at the top with a tap, a click or the keyboard |
| `npn-photo-viewer.gjs` | Decides who sees Download and Original image in the photo viewer |
| `npn-large-photographs.gjs` | Works out how large a photograph gets in the first post of a topic, and which copy of it to load |
| `npn-right-click.gjs` | Blocks the right-click menu on photographs |
| `npn-light-bulb.gjs` | Adds the light bulb to the editor |
| `npn-social-names.gjs` | Shows each member's own Instagram and other names on their page, and mends links from a web address with a slash after the name. The icons come from the component normalized-profile-links. |
| `npn-composer-title.gjs` | Puts the cursor in the title of a new topic |
| `npn-admin-account.gjs` | Notices when you're signed in as the site's own admin account |
| `npn-dropped-connection.gjs` | Keeps what a member wrote when the connection drops as they press Reply. Its two helpers are in `lib/`. |
| `npn-draft-after-a-drop.gjs` | Stops a false "Draft is being edited in another window" after that |
| `npn-edited.gjs` | Says "Edited" on a post in place of the pencil, for people who can't open the post's history |
| `npn-message-over-reply.gjs` | Keeps an iPhone or iPad from standing still when a message comes over the reply box |
| `npn-plain-box.gjs` | Opens the reply box with the plain editor, and a line that says so, when the usual one didn't load |
| `npn-message-aloud.gjs` | Has a message window read aloud as it opens, for members who listen to the forum |
| `npn-heart-tap.gjs` | Lets a finger take a heart back, and choose another reaction, on a screen as wide as an iPad |
| `npn-list-place.gjs` | Brings people back to the photograph they opened when they go Back to a list. It's for the masonry layout of Topic List Thumbnails. |
| `npn-icon-retry.gjs` | Asks for the icons again when they didn't load |
| `npn-text-limits.gjs` | Keeps the text on a phone between 16 and 28 pixels when it follows the phone's own setting |
| `npn-footer-icon.gjs` | Draws the Instagram icon in the footer |

If one of them breaks after a Discourse update, the others and the forum carry on,
and admins see a notice at the top of the page.

**The words** on the Create Post menu and the light bulb, the message after a dropped
connection, the line above the plain editor, and "Edited" on a post are in
`locales/en.yml`.

**Two settings** are on the component's page in the forum's admin: `create_post_menu`
turns the Create Post menu on, and `admin_account` is the username that gets the red
warning. `settings.yml` says more about them.

`common/head_tag.html` does two things. One line lets Chrome on Android follow the
phone's text size. The rest fetches the forum's typefaces while the forum is still
loading. The component **Google Fonts** asks for them only once the page is on the screen,
so the words changed typeface in front of the reader, lines broke elsewhere, and the lists
jumped. After a change of typeface in that component, copy its new address (the one that
starts with `https://fonts.googleapis.com/css2`) and the names into this file. An old
address does no harm, but the jump comes back.

`not-loaded/` keeps the code of old components for their history. Discourse doesn't
read it.

## How a change reaches the forum

1. The change is merged into the branch `main` here. Members see nothing yet.
2. In the forum's admin, open Appearance, then Components, then **zz NPN Styles**.
3. Press **Check for updates**, then **Update to latest**.
4. Reload the forum.

A rebuild of the forum brings the newest version too.

## How to go back

On GitHub, open the pull request that made the change and press **Revert**. Merge the
new pull request that this makes, and then do steps 2 to 4 above.

There is one exception. The pull request that moved the 12 old components here (see
below) also took over their work. Before you revert that one, switch the 12 on again
under Included components in the theme's settings. Without them and without these
styles, the forum loses much of its look.

## The old components

These styles used to be in 12 components that were made in the forum's admin. They're
switched off there, and git's history has them word for word. The four scripts that
replaced one of them wait while the old one is on, so nothing runs twice. Once those
four are deleted in the admin, `lib/old-component.js` and the lines that use it can go:

| Script | Old component |
|--|--|
| `npn-right-click.gjs` | 36 Disable Right Click on Images |
| `npn-light-bulb.gjs` | 293 Composer Critique Button |
| `npn-admin-account.gjs` | 341 Admin Indicator |
| `npn-menu-bar.gjs` | 342 Header Submenus Modify |
