import AutoButtonsByPositionComponent from "src/decidim/admin/auto_buttons_by_position.component"
import AutoLabelByPositionComponent from "src/decidim/volunteering/shared/admin/auto_label_by_position.component"
import createSortList from "src/decidim/admin/sort_list.component"
import createDynamicFields from "src/decidim/admin/dynamic_fields.component"
import { initializeInputCounter } from "src/decidim/utils/form_util"
import {setLocalizedFieldRequired, updateFormValidation} from 'src/decidim/volunteering/offers/admin/offer_form_helpers'

$(() => {
  const wrapperSelector = ".offer-extra-benefits";
  const fieldSelector = ".offer-extra-benefit";
  const predefinedBenefitsCheckboxes = document.querySelectorAll('input[type="checkbox"][name*="offer[volunteer_benefits]"]')
  const extraBenefitsList = document.querySelector('.offer-extra-benefits-list');
  const offerForm = document.getElementById('offer-form');

  const autoLabelByPosition = new AutoLabelByPositionComponent({
    listSelector: ".offer-extra-benefit:not(.hidden)",
    labelSelector: ".card-title span:first",
    onPositionComputed: (el, idx) => {
      $(el).find("input[name$=\\[position\\]]").val(idx);
    }
  });

  const autoButtonsByPosition = new AutoButtonsByPositionComponent({
    listSelector: ".offer-extra-benefit:not(.hidden)",
    hideOnFirstSelector: ".move-up-extra-benefit",
    hideOnLastSelector: ".move-down-extra-benefit"
  });

  const createSortableList = () => {
    createSortList(".offer-extra-benefits-list:not(.published)", {
      handle: ".extra-benefit-divider",
      placeholder: '<div style="border-style: dashed; border-color: #000"></div>',
      forcePlaceholderSize: true,
      onSortUpdate: () => { autoLabelByPosition.run() }
    });
  };

  const hideDeletedExtraBenefit = ($target) => {
    const inputDeleted = $target.find("input[name$=\\[deleted\\]]").val();

    if (inputDeleted === "true") {
      $target.addClass("hidden");
      $target.hide();
    }
  };

  createDynamicFields({
    placeholderId: "offer-extra-benefit-id",
    wrapperSelector: wrapperSelector,
    containerSelector: ".offer-extra-benefits-list",
    fieldSelector: fieldSelector,
    addFieldButtonSelector: ".add-extra-benefit",
    removeFieldButtonSelector: ".remove-extra-benefit",
    moveUpFieldButtonSelector: ".move-up-extra-benefit",
    moveDownFieldButtonSelector: ".move-down-extra-benefit",
    onAddField: (element) => {
      createSortableList();
      setLocalizedFieldRequired(element[0], true);
      initializeInputCounter(element);
      autoLabelByPosition.run();
      autoButtonsByPosition.run();
      updatePredefinedBenefitsRequire(extraBenefitsList);
      updateBenefitsValidation();
      updateFormValidation();
    },
    onRemoveField: (element) => {
      setLocalizedFieldRequired(element[0], false);
      autoLabelByPosition.run();
      autoButtonsByPosition.run();
      updatePredefinedBenefitsRequire(extraBenefitsList);
      updateBenefitsValidation();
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

    hideDeletedExtraBenefit($target);
  });

  autoLabelByPosition.run();
  autoButtonsByPosition.run();

  updatePredefinedBenefitsRequire(extraBenefitsList);

  function updateBenefitsValidation() {
    $(offerForm).foundation('validateCheckbox', predefinedBenefitsCheckboxes[0].name);
  }

  function updatePredefinedBenefitsRequire(extraBenefits) {
    predefinedBenefitsCheckboxes.forEach(checkbox => checkbox.required = !extraBenefits.children.length);
  }
})
