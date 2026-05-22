import AutoButtonsByPositionComponent from "src/decidim/admin/auto_buttons_by_position.component"
import AutoLabelByPositionComponent from "src/decidim/admin/auto_label_by_position.component"
import createSortList from "src/decidim/admin/sort_list.component"
import createDynamicFields from "src/decidim/admin/dynamic_fields.component"
import {updateFormValidation} from 'src/decidim/utils/form_util'

$(() => {

    const eventForm = document.getElementById('event-form');
    const autoLabelByPosition = new AutoLabelByPositionComponent({
        listSelector: ".event-extra-sponsorship:not(.hidden)",
        labelSelector: ".card-title span:first",
        onPositionComputed: (el, idx) => {
            $(el).find("input[name$=\\[sponsorship\\]]").val(idx);
        }
    });

    const autoButtonsByPosition = new AutoButtonsByPositionComponent({
        listSelector: ".event-extra-sponsorship:not(.hidden)",
        hideOnFirstSelector: ".move-up-sponsorship",
        hideOnLastSelector: ".move-down-sponsorship"
    });

    const createSortableList = () => {
        createSortList("#event-extra-sponsorships-list:not(.published)", {
            handle: ".sponsorship-divider",
            placeholder: '<div style="border-style: dashed; border-color: #000"></div>',
            forcePlaceholderSize: true,
            onSortUpdate: () => { autoLabelByPosition.run() }
        });
    };

    createDynamicFields({
        placeholderId: "event-extra-sponsorship-id",
        wrapperSelector: '.event-extra-sponsorships',
        containerSelector: "#event-extra-sponsorships-list",
        fieldSelector: '.event-extra-sponsorship',
        addFieldButtonSelector: "#add-sponsorship-btn",
        removeFieldButtonSelector: ".remove-sponsorship",
        moveUpFieldButtonSelector: ".move-up-sponsorship",
        moveDownFieldButtonSelector: ".move-down-sponsorship",
        onAddField: () => {
            createSortableList();
            updateFormValidation(eventForm);
            autoLabelByPosition.run();
            autoButtonsByPosition.run();
        },
        onRemoveField: () => {
            updateFormValidation(eventForm);
            autoLabelByPosition.run();
            autoButtonsByPosition.run();
        },
        onMoveUpField: () => {
            autoLabelByPosition.run();
            autoButtonsByPosition.run();
        },
        onMoveDownField: () => {
            autoLabelByPosition.run();
            autoButtonsByPosition.run();
        }
    });

    createSortableList();

    autoLabelByPosition.run();
    autoButtonsByPosition.run();
})
