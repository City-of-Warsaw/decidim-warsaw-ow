const LOCALES = ["pl", "en"];

export function localePrefix() {
  const segment = window.location.pathname.split("/")[1];
  return LOCALES.includes(segment) ? `/${segment}` : "";
}

export function withAdminLocale(path) {
  const normalized = path.startsWith("/") ? path : `/${path}`;
  const prefix = localePrefix();
  if (!prefix || normalized === prefix || normalized.startsWith(`${prefix}/`)) {
    return normalized;
  }

  return `${prefix}${normalized}`;
}
