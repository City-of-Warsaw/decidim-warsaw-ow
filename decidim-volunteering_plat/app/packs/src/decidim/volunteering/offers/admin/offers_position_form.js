import AutoButtonsByPositionComponent from "src/decidim/admin/auto_buttons_by_position.component"
import AutoLabelByPositionComponent from "src/decidim/volunteering/shared/admin/auto_label_by_position.component"
import createSortList from "src/decidim/admin/sort_list.component"
import createDynamicFields from "src/decidim/admin/dynamic_fields.component"
import { initializeInputCounter } from "src/decidim/utils/form_util"
import {togglePositionsRequiredErrorMessage, setLocalizedFieldRequired, updateFormValidation} from 'src/decidim/volunteering/offers/admin/offer_form_helpers'

$(() => {
  const maxPositionsCount = 20;
  const addPositionSelector = '.add-position';
  const removePositionSelector = '.remove-position';
  const wrapperSelector = ".offer-positions";
  const positionsListSelector = ".offer-positions-list";
  const fieldSelector = ".offer-position";

  const offerPositionsWrapperElement = document.querySelector(wrapperSelector);
  const addPositionButton = offerPositionsWrapperElement.querySelector(addPositionSelector);
  const positionsEnabledElement = document.getElementById('positions-enabled');
  const positionsContainer = offerPositionsWrapperElement.querySelector(positionsListSelector);

  const autoLabelByPosition = new AutoLabelByPositionComponent({
    listSelector: ".offer-position:not(.hidden)",
    labelSelector: ".card-title span:first",
    onPositionComputed: (el, idx) => {
      $(el).find("input[name$=\\[position\\]]").val(idx);
    }
  });

  const autoButtonsByPosition = new AutoButtonsByPositionComponent({
    listSelector: ".offer-position:not(.hidden)",
    hideOnFirstSelector: ".move-up-position",
    hideOnLastSelector: ".move-down-position"
  });

  const createSortableList = () => {
    createSortList(".offer-positions-list:not(.published)", {
      handle: ".position-divider",
      placeholder: '<div style="border-style: dashed; border-color: #000"></div>',
      forcePlaceholderSize: true,
      onSortUpdate: () => { autoLabelByPosition.run() }
    });
  };

  const hideDeletedPosition = ($target) => {
    const inputDeleted = $target.find("input[name$=\\[deleted\\]]").val();

    if (inputDeleted === "true") {
      $target.addClass("hidden");
      $target.hide();
    }
  };

  createDynamicFields({
    placeholderId: "offer-position-id",
    wrapperSelector: wrapperSelector,
    containerSelector: positionsListSelector,
    fieldSelector: fieldSelector,
    addFieldButtonSelector: addPositionSelector,
    removeFieldButtonSelector: removePositionSelector,
    moveUpFieldButtonSelector: ".move-up-position",
    moveDownFieldButtonSelector: ".move-down-position",
    onAddField: (element) => {
      createSortableList();
      togglePositionsRequiredErrorMessage();
      setLocalizedFieldRequired(element[0], true);
      initializeInputCounter(element);
      autoLabelByPosition.run();
      autoButtonsByPosition.run();
      updateFormValidation();
      checkAndUpdatePositionsValidation();
    },
    onRemoveField: (element, x) => {
      console.log(element, element.parentElement, x);
      togglePositionsRequiredErrorMessage();
      setLocalizedFieldRequired(element[0], false);
      autoLabelByPosition.run();
      autoButtonsByPosition.run();
      updateFormValidation();
      checkAndUpdatePositionsValidation();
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

    hideDeletedPosition($target);
  });

  autoLabelByPosition.run();
  autoButtonsByPosition.run();
  checkAndUpdatePositionsValidation();

  function checkAndUpdatePositionsValidation() {
    if (!addPositionButton) {
      return;
    }
    const tooltipElement = addPositionButton.querySelector('[data-tooltip]');
    const positionsCount = positionsContainer.childElementCount;
    addPositionButton.disabled = positionsCount >= maxPositionsCount;
    tooltipElement.setAttribute('data-tooltip-disabled', (!addPositionButton.disabled).toString());
    if (positionsCount <= maxPositionsCount) {
      offerPositionsWrapperElement.setAttribute('data-invalid-group', 'false');
      positionsEnabledElement.setAttribute('data-invalid-group', 'false');
    }
  }
})
