const ms =
        typeof window !== 'undefined' && window.multipleSelect !== undefined
                ? window.multipleSelect
                : ({ locales: {} });

export const Polish = {
    formatFilterPlaceholder() {
        return 'Wprowadź tekst, aby zawęzić listę';
    },
    formatSelectAll() {
        return 'Wybierz wszystko';
    },
    formatAllSelected() {
        return 'Wszystko';
    },
    formatCountSelected(count, total) {
        return `Wybrano ${count} z ${total}`;
    },
    formatNoMatchesFound() {
        return 'Nie znaleziono';
    },
    formatOkButton() {
        return 'OK';
    },
};

(ms.locales)['pl'] = Polish;

export default ms.locales;
