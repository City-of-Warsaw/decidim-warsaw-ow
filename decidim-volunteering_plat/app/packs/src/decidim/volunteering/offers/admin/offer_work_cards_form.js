import AutoButtonsByPositionComponent from "src/decidim/admin/auto_buttons_by_position.component"
import AutoLabelByPositionComponent from "src/decidim/volunteering/shared/admin/auto_label_by_position.component"
import createSortList from "src/decidim/admin/sort_list.component"
import createDynamicFields from "src/decidim/admin/dynamic_fields.component"
import { validDateFormat, validTimeFormat } from "src/decidim/utils/date_util"
import { fixTranslatableFieldTab, syncFormValidatorInputs } from "src/decidim/utils/form_util"
import {registerOfferFormValidators} from "./offer_form_validators";

$(() => {
  const wrapperSelector = ".work-card-entries";
  const fieldSelector = ".work-card-entry";
  const visibleWorkCardFieldSelector = '.work-card-entry:not(.hidden)';

  const draftButtonSelector = "#draft-button";
  const finalButtonSelector = "#final-button";
  const workCardFormSelector = "#work-card-form";
  const workCardStatusSelector = "#work-card-status";
  const workCardEntriesElement = document.querySelector(wrapperSelector);
  const workCardEntriesTotalTimeElement = document.getElementById('work-card-entries-total-time');
  const confirmSubmitDialog = Decidim.currentDialogs['confirm-final-save-dialog'];

  const workCardForm = document.querySelector(workCardFormSelector);
  const formValidator = Stimulus.getControllerForElementAndIdentifier(workCardForm, 'form-validator')?.formValidator;
  registerOfferFormValidators(formValidator);

  confirmSubmitDialog.config.onClose = () => false;

  workCardForm.addEventListener('forminvalid.formvalidator', () => {
    if (confirmSubmitDialog.isOpen) {
      confirmSubmitDialog.close();
    }
  });

  document.querySelectorAll(fieldSelector).forEach(workCardRow => setWorkCardDateFieldsValidators(workCardRow));

  $(draftButtonSelector).on("click", (event) => {
    event.preventDefault();
    event.stopPropagation();
    $(workCardStatusSelector).val("draft");
    $(workCardFormSelector).submit();
  });

  $(finalButtonSelector).on("click", (event) => {
    event.preventDefault();
    event.stopPropagation();
    $(workCardStatusSelector).val("final");
    $(workCardFormSelector).submit();
  });

  const autoLabelByPosition = new AutoLabelByPositionComponent({
    listSelector: visibleWorkCardFieldSelector,
    labelSelector: ".work-card-entry__title .counter",
    onPositionComputed: (el, idx) => {
      $(el).find("input[name$=\\[position\\]]").val(idx);
    }
  });

  const autoButtonsByPosition = new AutoButtonsByPositionComponent({
    listSelector: visibleWorkCardFieldSelector,
    hideOnFirstSelector: ".move-up-work-card-entry",
    hideOnLastSelector: ".move-down-work-card-entry"
  });

  const createSortableList = () => {
    createSortList(".work-card-entries-list:not(.published)", {
      handle: ".work-card-entry-divider",
      placeholder: '<div style="border-style: dashed; border-color: #000"></div>',
      forcePlaceholderSize: true,
      onSortUpdate: () => { autoLabelByPosition.run() }
    });
  };

  const hideDeletedWorkCardEntry = ($target) => {
    const inputDeleted = $target.find("input[name$=\\[deleted\\]]").val();
    if (inputDeleted === "true") {
      $target.addClass("hidden");
      $target.hide();
    }
  };

  createDynamicFields({
    placeholderId: "work-card-entry-id",
    wrapperSelector: wrapperSelector,
    containerSelector: ".work-card-entries__list",
    fieldSelector: fieldSelector,
    addFieldButtonSelector: ".add-work-card-entry",
    removeFieldButtonSelector: ".remove-work-card-entry",
    moveUpFieldButtonSelector: ".move-up-work-card-entry",
    moveDownFieldButtonSelector: ".move-down-work-card-entry",
    onAddField: (element) => {
      createSortableList();
      autoLabelByPosition.run();
      autoButtonsByPosition.run();
      document.dispatchEvent(new CustomEvent("ajax:loaded", {detail: element[0]}));
      setTimeout(() => setWorkCardDateFieldsValidators(element[0]));
    },
    onRemoveField: (element) => {
      autoLabelByPosition.run();
      autoButtonsByPosition.run();
      updateTimeElement(workCardEntriesTotalTimeElement, formatTime(calculateWorkCardEntriesTotalTime()));
      element[0].querySelectorAll('input,textarea').forEach((element) => element.setAttribute('data-validator-ignore', ''));
      element[0].remove();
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
  updateTimeElement(workCardEntriesTotalTimeElement, formatTime(calculateWorkCardEntriesTotalTime()));
  document
    .querySelectorAll('.work-card-entries__list input[type="datetime-local"]')
    .forEach((input) => document.dispatchEvent(new CustomEvent('updateDatePickerInputs', { detail: input })))

  $(fieldSelector).each((idx, el) => {
    const $target = $(el);

    hideDeletedWorkCardEntry($target);
  });

  document.addEventListener('change', event => {
      if(!event.target.closest('.datepicker__datepicker-row')) {
          return;
      }
      const workCardEntry = event.target.closest(visibleWorkCardFieldSelector);
      updateTimeElement(workCardEntry.querySelector('.work-card-entry__entry-time'), formatTime(calculateWorkCardEntryTime(workCardEntry)));
      updateTimeElement(workCardEntriesTotalTimeElement, formatTime(calculateWorkCardEntriesTotalTime()));
  });

  fixTranslatableFieldTab(workCardEntriesElement);

  function updateTimeElement(element, time) {
      element.innerText = time;
  }

  function formatTime(timeInMinutes) {
      const timeInHours = timeInMinutes / 60
      const hours = Math.trunc(timeInHours);
      const minutes = timeInMinutes % 60;

      const parts = [];
      if (hours > 0) {
          parts.push(`${hours}h`);
      }
      parts.push(`${minutes}min`);
      return parts.join(' ');
  }

  function calculateWorkCardEntryTime(workCardEntryRow) {
      if (!workCardEntryRow) {
          return 0;
      }
      const [startDateInput, startTimeInput] = [...workCardEntryRow.querySelectorAll('.work-card-entry__start-date .datepicker__date-column > input,.work-card-entry__start-date .datepicker__time-column > input')];
      const [endDateInput, endTimeInput] = [...workCardEntryRow.querySelectorAll('.work-card-entry__end-date .datepicker__date-column > input,.work-card-entry__end-date .datepicker__time-column > input')];

      const validDatesFormat = [startDateInput, endDateInput].every(input => validDateFormat(input.value));
      const validTimesFormat = [startTimeInput, endTimeInput].every(input => validTimeFormat(input.value));
      const validControls = validDatesFormat && validTimesFormat && [startDateInput, startTimeInput, endDateInput, endTimeInput].every(input => input.value && input.getAttribute('aria-invalid') !== 'true');

      if (!validControls) {
          return 0;
      }

      const [startDay, startMonth, startYear] = startDateInput.value.split('/')
      const [startHours, startMinutes] = startTimeInput.value.split(':')
      const [endDay, endMonth, endYear] = endDateInput.value.split('/')
      const [endHours, endMinutes] = endTimeInput.value.split(':')
      const startDate = new Date(+startYear, +startMonth - 1, startDay, +startHours, +startMinutes);
      const endDate = new Date(+endYear, +endMonth - 1, endDay, +endHours, +endMinutes);

      if (startDate > endDate) {
          return 0;
      }

      return (endDate - startDate) / 1000 / 60
  }

  function calculateWorkCardEntriesTotalTime() {
      const workCardEntries = [...document.querySelectorAll(visibleWorkCardFieldSelector)];

      const times = workCardEntries.map(workCardEntry => calculateWorkCardEntryTime(workCardEntry))
      return times.reduce((accumulator, value) => accumulator + value, 0);
  }

  function setWorkCardDateFieldsValidators(workCardRow) {
      workCardRow.querySelectorAll('.datepicker__date-column > input').forEach(input => input.setAttribute('data-validator', 'date'));
      syncFormValidatorInputs(workCardForm);
  }

  autoLabelByPosition.run();
  autoButtonsByPosition.run();
})