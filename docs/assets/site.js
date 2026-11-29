// Expand the desktop contents; keep a short, native disclosure on phones.
document.querySelectorAll('details.manual-contents').forEach(contents => {
  contents.open = window.matchMedia('(min-width: 1101px)').matches;
});

// A direct creature link must reveal any folded reference containing it.
function revealGuideTarget() {
  let id;
  try { id = decodeURIComponent(location.hash.slice(1)); } catch { return; }
  const target = id && document.getElementById(id);
  if (!target) return;
  for (let node = target; node; node = node.parentElement) {
    if (node.tagName === 'DETAILS') node.open = true;
  }
  requestAnimationFrame(() => target.scrollIntoView());
}
window.addEventListener('hashchange', revealGuideTarget);
revealGuideTarget();

document.querySelectorAll('.site-nav a').forEach(link => {
  if (new URL(link.href).pathname === location.pathname) link.setAttribute('aria-current', 'page');
});
