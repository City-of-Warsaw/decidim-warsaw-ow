import AutoButtonsByPositionComponent from "src/decidim/admin/auto_buttons_by_position.component"
import AutoLabelByPositionComponent from "src/decidim/volunteering/shared/admin/auto_label_by_position.component"
import createSortList from "src/decidim/admin/sort_list.component"
import createDynamicFields from "src/decidim/admin/dynamic_fields.component"
import {initializeInputCounter, updateFormValidation} from 'src/decidim/utils/form_util'
import {toggleTasksRequiredErrorMessage, setLocalizedFieldRequired} from 'src/decidim/volunteering/offers/admin/offer_form_helpers'

$(() => {
  const maxTasksCount = 10;
  const addTaskSelector = '.add-task';
  const removeTaskSelector = '.remove-task';
  const wrapperSelector = ".offer-tasks";
  const fieldSelector = ".offer-task";
  const tasksListSelector = ".offer-tasks-list";
  const form = document.querySelector(wrapperSelector).closest('form');

  const offerTasksWrapperElement = document.querySelector(wrapperSelector);
  const addTaskButton = offerTasksWrapperElement.querySelector(addTaskSelector);
  const tasksContainer = offerTasksWrapperElement.querySelector(tasksListSelector);

  const autoLabelByPosition = new AutoLabelByPositionComponent({
    listSelector: ".offer-task:not(.hidden)",
    labelSelector: ".card-title span:first",
    onPositionComputed: (el, idx) => {
      $(el).find("input[name$=\\[position\\]]").val(idx);
    }
  });

  const autoButtonsByPosition = new AutoButtonsByPositionComponent({
    listSelector: ".offer-task:not(.hidden)",
    hideOnFirstSelector: ".move-up-task",
    hideOnLastSelector: ".move-down-task"
  });

  const createSortableList = () => {
    createSortList(".offer-tasks-list:not(.published)", {
      handle: ".task-divider",
      placeholder: '<div style="border-style: dashed; border-color: #000"></div>',
      forcePlaceholderSize: true,
      onSortUpdate: () => { autoLabelByPosition.run() }
    });
  };

  const hideDeletedTask = ($target) => {
    const inputDeleted = $target.find("input[name$=\\[deleted\\]]").val();

    if (inputDeleted === "true") {
      $target.addClass("hidden");
      $target.hide();
    }
  };

  createDynamicFields({
    placeholderId: "offer-task-id",
    wrapperSelector: wrapperSelector,
    containerSelector: tasksListSelector,
    fieldSelector: fieldSelector,
    addFieldButtonSelector: addTaskSelector,
    removeFieldButtonSelector: removeTaskSelector,
    moveUpFieldButtonSelector: ".move-up-task",
    moveDownFieldButtonSelector: ".move-down-task",
    onAddField: (element) => {
      createSortableList();
      setLocalizedFieldRequired(element[0], true);
      toggleTasksRequiredErrorMessage();
      initializeInputCounter(element);
      autoLabelByPosition.run();
      autoButtonsByPosition.run();
      updateFormValidation(form);
      checkAndUpdateTasksValidation();
    },
    onRemoveField: (element) => {
      toggleTasksRequiredErrorMessage();
      setLocalizedFieldRequired(element[0], false);
      autoLabelByPosition.run();
      autoButtonsByPosition.run();
      updateFormValidation(form);
      checkAndUpdateTasksValidation();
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

    hideDeletedTask($target);
  });

  autoLabelByPosition.run();
  autoButtonsByPosition.run();
  checkAndUpdateTasksValidation();

  function checkAndUpdateTasksValidation() {
    if (!addTaskButton) {
      return;
    }
    const tooltipElement = addTaskButton.querySelector('[data-tooltip]');
    const tasksCount = tasksContainer.childElementCount;
    addTaskButton.disabled = tasksCount >= maxTasksCount;
    tooltipElement.setAttribute('data-tooltip-disabled', (!addTaskButton.disabled).toString());
    if (tasksCount <= maxTasksCount) {
      offerTasksWrapperElement.setAttribute('data-invalid-group', 'false');
    }
  }
})
