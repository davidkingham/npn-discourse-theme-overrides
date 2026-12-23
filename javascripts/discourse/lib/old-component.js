// The forum still has some of the old components that this one replaces. While one
// of them is on, it's marked on the page with its number, and the new script waits.
// So nothing runs twice, and switching the old one back on is enough to go back.
export default function oldComponentIsOn(number) {
  return !!document.querySelector(`[data-theme-id="${number}"]`);
}
