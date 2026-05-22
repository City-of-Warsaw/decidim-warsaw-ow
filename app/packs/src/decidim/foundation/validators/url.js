export function url(
  $el
) {
  const raw = $el.val().trim();
  if (!raw) {
    return true
  }
  try {
    const url = new URL($el.val());
    return !$el.val().startsWith(' ') && !$el.val().endsWith(' ') && (url.protocol === 'http:' || url.protocol === 'https:');
  } catch (e) {
    return false
  }
}

Foundation.Abide.defaults.validators['url'] = url;