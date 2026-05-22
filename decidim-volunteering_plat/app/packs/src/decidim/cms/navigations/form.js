import createDynamicFields from "src/decidim/cms/navigations/dynamic_menu_fields.component"
import createSortList from "src/decidim/cms/navigations/sort_list.component"
import createTooltip from "src/decidim/tooltips"

const currentLang = document.documentElement.lang;

const menuClassName = '.nav-menu';
const menuListClassName = '.nav-menu__list';
const menuItemClassName = '.nav-menu__item';
const menuItemPlaceholderId = 'menu-item-id';
const menuItemEditClassName = ".nav-menu__edit-item";
const menuItemInputClassName = `input[name*="[title_${currentLang}]"]`;
const menuItemAddButtonClassName = `.nav-menu__add-item`;
const menuItemRemoveButtonClassName = `.nav-menu__remove-item`;

const createSortableList = () => {
    createSortList(".nav-menu__list", {
        handle: ".menu-item-drag",
        placeholder: '<div style="border-style: dashed; border-color: #001"></div>',
        forcePlaceholderSize: true,
        onSortUpdate: (e) => {
            updatePosition(e)
        }
    });
};

$(menuClassName).on('input', menuItemInputClassName, event => {
    const listItem = $(event.currentTarget).closest(menuItemClassName);
    listItem.find('.nav-menu__item-title').first().html(event.target.value);
});

$(menuClassName).on("click", menuItemEditClassName, (event) => {
    $(event.currentTarget).closest(menuItemClassName).find('fieldset').first().toggleClass('hidden');
});

createDynamicFields({
    containerSelector: menuListClassName,
    fieldSelector: menuItemClassName,
    wrapperSelector: menuClassName,
    addFieldButtonSelector: menuItemAddButtonClassName,
    removeFieldButtonSelector: menuItemRemoveButtonClassName,
    placeholderId: menuItemPlaceholderId,
    onAddField: (e, { uid }) => {
        createSortableList();
        addTooltips(e);
        updateMenuItemTempId(e, uid);
        updateParentId(e, uid);
        updatePosition(e);
        updateAddButton(e);
        setFocusOnMenuItemTitleField(e, currentLang);
    },
    onRemoveField: (e) => {
        moveElements(e);
        handleRemoveItem(e);
    }
});

function moveElements(event) {
    const currentItemChildren = $(event).find(menuListClassName).first().children();
    currentItemChildren.each((_, element) => {
        $(element).insertBefore($(event))
        updateParentId(element)
        updatePosition(element);
        updateAddButton(element);
    });
}

function addTooltips(element) {
    element.find("[data-tooltip]").each((_, node) => createTooltip(node));
}

function updateAddButton(element) {
    const hasParent = !!findElementByName(element, 'menu_item_parent_id').val().length;
    const addButton = $(element).find(menuItemAddButtonClassName);
    addButton.toggleClass('hidden', hasParent);
    addButton.attr('disabled', hasParent);
}

function updateMenuItemTempId(element, uid) {
    const itemTempIdInput = findElementByName(element, 'menu_item_temp_id');
    itemTempIdInput.val(uid);
}

function updateParentId(event, uid = null) {
    const parentListItem = $(event).parent().closest(menuItemClassName);
    let parentId = findElementByName(parentListItem, 'id').val();
    if (parentListItem.length && !parentId) {
        parentId = findElementByName(parentListItem, 'menu_item_temp_id').val();
    }
    const itemParentIdInput = findElementByName(event, 'menu_item_parent_id');
    itemParentIdInput.val(parentId);
}

function updatePosition(event) {
    const updatingItems = $(event).parent().children();
    updatingItems.each((index, element) => findElementByName(element, 'position').val(index));
}

function findElementByName(element, name) {
    return $(element).find(`input[name*="${name}"]`).first()
}

function handleRemoveItem(element) {
    const idInput = findElementByName(element, '[id]');
    const deletedInput = findElementByName(element, 'deleted');
    if (!idInput.val() && deletedInput.val() === 'true') {
        element.remove();
    }
}

function setFocusOnMenuItemTitleField(listItem, locale) {
    findElementByName(listItem, `title_${locale}`).focus();
}

createSortableList();
