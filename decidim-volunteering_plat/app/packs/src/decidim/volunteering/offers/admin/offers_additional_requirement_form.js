import AutoButtonsByPositionComponent from "src/decidim/admin/auto_buttons_by_position.component"
import AutoLabelByPositionComponent from "src/decidim/volunteering/shared/admin/auto_label_by_position.component"
import createSortList from "src/decidim/admin/sort_list.component"
import createDynamicFields from "src/decidim/admin/dynamic_fields.component"
import { initializeInputCounter } from "src/decidim/utils/form_util"
import { setLocalizedFieldRequired, updateFormValidation} from 'src/decidim/volunteering/offers/admin/offer_form_helpers'

$(() => {
  const wrapperSelector = ".offer-additional-requirements";
  const fieldSelector = ".offer-additional-requirement";

  const autoLabelByPosition = new AutoLabelByPositionComponent({
    listSelector: ".offer-additional-requirement:not(.hidden)",
    labelSelector: ".card-title span:first",
    onPositionComputed: (el, idx) => {
      $(el).find("input[name$=\\[position\\]]").val(idx);
    }
  });

  const autoButtonsByPosition = new AutoButtonsByPositionComponent({
    listSelector: ".offer-additional-requirement:not(.hidden)",
    hideOnFirstSelector: ".move-up-additional-requirement",
    hideOnLastSelector: ".move-down-additional-requirement"
  });

  const createSortableList = () => {
    createSortList(".offer-additional-requirements-list:not(.published)", {
      handle: ".additional-requirement-divider",
      placeholder: '<div style="border-style: dashed; border-color: #000"></div>',
      forcePlaceholderSize: true,
      onSortUpdate: () => { autoLabelByPosition.run() }
    });
  };

  const hideDeletedAdditionalRequirement = ($target) => {
    const inputDeleted = $target.find("input[name$=\\[deleted\\]]").val();

    if (inputDeleted === "true") {
      $target.addClass("hidden");
      $target.hide();
    }
  };

  createDynamicFields({
    placeholderId: "offer-additional-requirement-id",
    wrapperSelector: wrapperSelector,
    containerSelector: ".offer-additional-requirements-list",
    fieldSelector: fieldSelector,
    addFieldButtonSelector: ".add-additional-requirement",
    removeFieldButtonSelector: ".remove-additional-requirement",
    moveUpFieldButtonSelector: ".move-up-additional-requirement",
    moveDownFieldButtonSelector: ".move-down-additional-requirement",
    onAddField: (element) => {
      createSortableList();
      setLocalizedFieldRequired(element[0], true);
      initializeInputCounter(element);
      autoLabelByPosition.run();
      autoButtonsByPosition.run();
      updateFormValidation();
    },
    onRemoveField: (element) => {
      setLocalizedFieldRequired(element[0], false);
      autoLabelByPosition.run();
      autoButtonsByPosition.run();
      updateFormValidation();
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

  $(fieldSelector).each((idx, el) => {
    const $target = $(el);

    hideDeletedAdditionalRequirement($target);
  });

  autoLabelByPosition.run();
  autoButtonsByPosition.run();
})
