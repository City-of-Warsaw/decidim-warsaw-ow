import { registerAbideValidator } from "./register_abide_validator";

export function url(element) {
    const raw = element.value;
    if (!raw.trim()) {
        return true;
    }
    try {
        const parsedUrl = new URL(raw);
        return !raw.startsWith(" ") && !raw.endsWith(" ") && (parsedUrl.protocol === "http:" || parsedUrl.protocol === "https:");
    } catch {
        return false;
    }
}

registerAbideValidator("url", url);
