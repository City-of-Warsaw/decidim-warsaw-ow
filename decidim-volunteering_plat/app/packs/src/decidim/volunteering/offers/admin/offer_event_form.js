import createDynamicFields from "src/decidim/admin/dynamic_fields.component"
import AutoLabelByPositionComponent from "src/decidim/volunteering/shared/admin/auto_label_by_position.component"
import {getDictionary} from "src/decidim/refactor/moved/i18n";
import {dateToInputFormat, parseIsoDateAsLocal} from 'src/decidim/utils/date_util';
import {displayTime} from 'src/decidim/utils/datepicker_util';
import {displayDate} from 'src/decidim/datepicker/datepicker_functions';
import {updateRepeatableFieldTabIds, syncFormValidatorInputs} from "src/decidim/utils/form_util";
import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';
import TargetGroupRecipientsPreview from 'src/decidim/volunteering/offers/admin/target_group_recipients_preview';
import {registerOfferFormValidators} from "./offer_form_validators";
import {composeOneDayBlockEndAt} from "./offer_event_block_end_date";
import {linkBlockFieldError} from "./offer_event_block_errors";
import {scopeAccountFormErrors} from "src/decidim/volunteering/account/form_errors";

$(() => {
    const i18nDate = getDictionary("date.formats");
    const i18nTime = getDictionary("time");
    const formats = {order: i18nDate.order, separator: i18nDate.separator, time: i18nTime.clock_format || 24}
    const placeholderId = 'offer-event-block-id';

    const blocksContainer = document.getElementById('blocks-container');
    const eventStartAtDateInput = document.querySelector('#offer_event_start_date_date');
    const eventEndAtDateInput = document.querySelector('#offer_event_end_date_date');
    const singleEventBlockContainer = document.querySelector('#single-event-block');
    const eventSingleBlockStartTimeInput = document.querySelector('#single-event-block input[name="offer_event[start_time]"]');
    const eventSingleBlockEndTimeInput = document.querySelector('#single-event-block input[name="offer_event[end_time]"]');
    const targetGroupFieldset = document.getElementById('target-group-radios');
    const targetGroups = document.getElementById('target-groups');
    const offerEventForm = document.querySelector('.edit_offer_event');
    const recipientsPreviewContainer = document.getElementById('offer-event-recipients-summary') ||
        document.querySelector('[data-target-group-recipients-preview]');
    let recipientsPreview = null;

    const hasBlocksNoRadio = document.getElementById('has_blocks_no');
    const hasBlocksYesRadio = document.getElementById('has_blocks_yes');
    const noBlocksSection = document.getElementById('no-blocks-section');
    const blocksSection = document.getElementById('blocks-section');
    const addBlockButton = document.getElementById('add-block-button');
    const isEditForm = !!document.getElementById('edit-offer-event-form');
    const formValidator = Stimulus.getControllerForElementAndIdentifier(offerEventForm, 'form-validator').formValidator;
    registerOfferFormValidators(formValidator);
    scopeAccountFormErrors(formValidator);

    let initialData = {
        eventStartDate: null,
        eventEndDate: null,
        singleBlockStartTime: null,
        singleBlockEndTime: null,
        blocksWithRegisteredUsers: []
    }
    let eventBlockBulkValidation = false;
    let changedEventDataConfirmed = false;

    const updateEventConfirmButton = document.getElementById('update-event-confirm-button');
    const eventBlockDeleteConfirmationDialog = Decidim.currentDialogs['deleted-event-block-dialog'];
    const changedEventBlockConfirmationDialog = Decidim.currentDialogs['changed-event-block-dialog'];

    createFormSubmitGuard(offerEventForm, { formActionsRoot: '.form-actions' });
    saveInitialEventData();
    initRemovingBlockWithRegisteredUsers();
    isInitialDataChanged();

    updateEventConfirmButton.addEventListener('click', () => {
        changedEventDataConfirmed = true;
        offerEventForm.submit();
        changedEventBlockConfirmationDialog.close();
    });

    function saveInitialEventData() {
        const blocks = [...blocksContainer.querySelectorAll('.event-block')];
        initialData.eventStartDate = eventStartAtDateInput.value;
        initialData.eventEndDate = eventEndAtDateInput.value;
        initialData.blocksWithRegisteredUsers = blocks.filter(block => parseInt(block.dataset.eventRegistrationsCount) > 0)
          .map(block => ({id: block.id, value: getBlockData(block)}));
        initialData.singleBlockStartTime = eventSingleBlockStartTimeInput.value;
        initialData.singleBlockEndTime = eventSingleBlockEndTimeInput.value;
    }

    function getChangedBlocks() {
        const { blocksWithRegisteredUsers } = initialData;
        return blocksWithRegisteredUsers.filter((block) => {
            const {id, value} = block;
            const currentBlockElement = document.getElementById(id);
            if (!currentBlockElement || currentBlockElement.classList.contains('hidden')) {
                return false;
            }
            const currentBlockData = getBlockData(currentBlockElement);

            return value.blockStartDate !== currentBlockData.blockStartDate ||
                value.blockStartTime !== currentBlockData.blockStartTime ||
                value.blockEndDate !== currentBlockData.blockEndDate ||
                value.blockEndTime !== currentBlockData.blockEndTime
        })
    }

    function isInitialDataChanged() {
        if (hasBlocksYesRadio.checked) {
            return !!getChangedBlocks().length;
        }
        const { singleBlockStartTime, singleBlockEndTime, eventStartDate, eventEndDate } = initialData;
        return singleBlockStartTime !== eventSingleBlockStartTimeInput.value ||
            singleBlockEndTime!== eventSingleBlockEndTimeInput.value ||
            eventStartDate !== eventStartAtDateInput.value  ||
            eventEndDate !== eventEndAtDateInput.value
    }

    function getBlockData(block) {
        return {
            blockStartDate: block.querySelector('.event-block__start-date .datepicker__date-column input').value,
            blockStartTime: block.querySelector('.event-block__start-date .datepicker__time-column input').value,
            blockEndDate: block.querySelector('.event-block__end-date .datepicker__date-column input').value,
            blockEndTime: block.querySelector('.event-block__end-date .datepicker__time-column input').value,
        }
    }

    function handleChangedEventBlockWithRegistrations() {
        isInitialDataChanged()
    }

    function updateDialogChangedEventBlocksList() {
        const changedBlocks = getChangedBlocks().map(item => {
            const eventBlock = document.getElementById(item.id);
            const blockIndex = eventBlock.querySelector('.event-block__title').innerText;
            const blockName = eventBlock.querySelector(`.tabs-panel [name*="title_${document.documentElement.lang}"]`).value;
            return `${blockIndex} (${blockName})`;
        });
        const changedEventBlocksList = document.getElementById('changed-event-blocks-list');
        changedEventBlocksList.innerText = changedBlocks.join(', ');
    }

    function hasRegistrations() {
        return [...offerEventForm.querySelectorAll('[data-event-registrations-count]')].reduce((acc, el) => acc + parseInt(el.dataset.eventRegistrationsCount), 0) > 0;
    }

    $(offerEventForm).on('submit', event => {
        const dataChanged = isInitialDataChanged();

        if (hasRegistrations() && dataChanged && !changedEventDataConfirmed && isEditForm) {
            event.preventDefault();
            if (hasBlocksYesRadio.checked) {
                updateDialogChangedEventBlocksList();
            }
            changedEventBlockConfirmationDialog.open();
            return;
        }
        handleChangedEventBlockWithRegistrations(event);
    });

    offerEventForm.addEventListener('invalid.formvalidator', (event) => {
        checkEventBlockDateInputsGroupValidation(event.detail?.input || event.target);
    }, true);

    offerEventForm.addEventListener('valid.formvalidator', (event) => {
        checkEventBlockDateInputsGroupValidation(event.detail?.input || event.target);
    }, true);

    blocksContainer.querySelectorAll('.event-block:not(.hidden)').forEach(block => {
        setEventBlockValidators(block);
    });

    if (targetGroupFieldset) {
        targetGroupFieldset.addEventListener('change', handleTargetGroupChange);
    }

    if (targetGroups) {
        targetGroups.addEventListener('change', handleTargetGroupFiltersChange);
    }

    initializeRecipientsPreview();
    syncRecipientsSummaryVisibility();

    function handleTargetGroupChange(event) {
        if (event.target.type !== 'radio') {
            return;
        }

        const allOptionSelected = event.target.value === 'all'
        targetGroups?.classList.toggle('hidden', allOptionSelected);
        if (allOptionSelected) {
            targetGroups?.querySelectorAll('input[type="checkbox"]').forEach(checkbox => checkbox.checked = false);
        }

        syncRecipientsSummaryVisibility();
    }

    function handleTargetGroupFiltersChange(event) {
        if (event.target.type !== 'checkbox') {
            return;
        }

        syncRecipientsSummaryVisibility();
    }

    function initializeRecipientsPreview() {
        if (!recipientsPreviewContainer) {
            return;
        }

        recipientsPreview = new TargetGroupRecipientsPreview(recipientsPreviewContainer, {
            shouldSkipUpdate: () => !isRecipientsSummaryVisible(),
            buildQueryParams: () => ({
                target_group: getSelectedTargetGroupValue(),
                allowed_application_statuses: collectCheckedValues('allowed_application_statuses'),
                position_ids: collectCheckedValues('position_ids'),
                task_team_ids: collectCheckedValues('task_team_ids'),
                offer_tag_ids: collectCheckedValues('offer_tag_ids')
            })
        });

        const originalRenderPreview = recipientsPreview.renderPreview.bind(recipientsPreview);
        recipientsPreview.renderPreview = (preview) => {
            applySummaryState(preview.state);
            originalRenderPreview(preview);
        };
    }

    function syncRecipientsSummaryVisibility() {
        if (!recipientsPreviewContainer) {
            return;
        }

        const visible = isRecipientsSummaryVisible();
        recipientsPreviewContainer.classList.toggle('hidden', !visible);

        if (visible) {
            recipientsPreview?.update();
        }
    }

    function isRecipientsSummaryVisible() {
        const targetGroup = getSelectedTargetGroupValue();

        return targetGroup === 'all' || targetGroup === 'narrow';
    }

    function applySummaryState(state) {
        if (!recipientsPreviewContainer) {
            return;
        }

        const ready = state === 'ready';
        recipientsPreviewContainer.dataset.state = state || '';
        recipientsPreviewContainer.classList.toggle('border-success-200', ready);
        recipientsPreviewContainer.classList.toggle('bg-success-50', ready);
        recipientsPreviewContainer.classList.toggle('text-success-800', ready);
        recipientsPreviewContainer.classList.toggle('border-error-200', !ready);
        recipientsPreviewContainer.classList.toggle('bg-error-50', !ready);
        recipientsPreviewContainer.classList.toggle('text-error-800', !ready);
    }

    function getSelectedTargetGroupValue() {
        if (!targetGroupFieldset) {
            return 'all';
        }

        const selectedRadio = targetGroupFieldset.querySelector('input[type="radio"]:checked');
        return selectedRadio?.value || null;
    }

    function collectCheckedValues(fieldName) {
        if (!targetGroups) {
            return [];
        }

        return [...targetGroups.querySelectorAll(`input[type="checkbox"][name*="${fieldName}"]:checked`)]
            .map((checkbox) => checkbox.value);
    }

    function updateEventBlocksValidationAttributes() {
        [...blocksContainer.children].forEach(block => {
            block.querySelectorAll('.event-block__date').forEach(dateBlock => {
                const dateInput = dateBlock.querySelector('.datepicker__date-column input');
                const timeInput = dateBlock.querySelector('.datepicker__time-column input');
                if (!dateInput || !timeInput) {
                    return;
                }

                dateBlock.querySelectorAll('.form-error[data-form-error-for]:not([data-form-error-on])').forEach(errorElement => {
                    errorElement.setAttribute('data-form-error-on', 'required');
                });

                dateBlock.querySelectorAll('.form-error[data-form-error-on]:not([data-form-error-for])').forEach(errorElement => {
                    [dateInput, timeInput].forEach(input => {
                        const linkedError = linkBlockFieldError(errorElement, input);
                        if (linkedError) {
                            input.parentElement.appendChild(linkedError);
                        }
                    });
                    errorElement.remove();
                });
            });
        });
        syncFormValidatorInputs(offerEventForm);
    }

    function setEndDateColumnValidation(dateColumnInput, validate) {
        if (!dateColumnInput) {
            return;
        }

        if (validate) {
            dateColumnInput.setAttribute('required', '');
            dateColumnInput.removeAttribute('data-validator-ignore');
            return;
        }

        dateColumnInput.removeAttribute('required');
        dateColumnInput.setAttribute('data-validator-ignore', '');
        dateColumnInput.removeAttribute('aria-invalid');
        clearValidationErrors(dateColumnInput);
    }

    function updateEventEndDateBlocksVisibility() {
        const blocksContainerElement = document.getElementById('blocks-container');
        if (!blocksContainerElement) {
            return;
        }

        const blocks = blocksContainerElement.querySelectorAll(
            '.event-block:not(.hidden) .event-block__end-date');
        const isOnDayEvent = onDayEvent();
        const eventStartDateHiddenInput = document.querySelector('input[name="offer_event[start_date]"]');
        const eventDate = isOnDayEvent ? parseIsoDateAsLocal(eventStartDateHiddenInput?.value) : null;
        blocks.forEach(block => {
            const dateColumnWrapper = block.querySelector('.datepicker__date-column-wrapper');
            const blockEndAtInput = block.querySelector('input[name*="[end_at]"]');
            if (!dateColumnWrapper || !blockEndAtInput) {
                return;
            }

            const dateColumnInput = block.querySelector('.datepicker__date-column input');
            setEndDateColumnValidation(dateColumnInput, !isOnDayEvent);

            // A one-day event hides the end date. Keep it equal to the event day so the
            // time picker can build end_at, and skip validation of the hidden date field.
            if (eventDate && dateColumnInput) {
                dateColumnInput.value = displayDate(eventDate, formats);
                const timeInput = block.querySelector('.datepicker__time-column input');
                const endAt = composeOneDayBlockEndAt(eventDate, timeInput?.value, blockEndAtInput.value);
                if (endAt) {
                    blockEndAtInput.value = endAt;
                }
            }
            dateColumnWrapper.classList.toggle('invisible', isOnDayEvent);
        });
    }

    function whenBlockDatepickersReady(block, callback) {
        if (!block) {
            return;
        }

        const dateGroups = [
            block.querySelector('.event-block__start-date'),
            block.querySelector('.event-block__end-date')
        ].filter(Boolean);

        const pendingGroups = dateGroups.filter((dateGroup) => !dateGroup.querySelector('.datepicker__date-column-wrapper'));
        if (pendingGroups.length === 0) {
            callback();
            return;
        }

        let remaining = pendingGroups.length;
        pendingGroups.forEach((dateGroup) => {
            dateGroup.addEventListener('wc-datepicker.ready', () => {
                remaining -= 1;
                if (remaining === 0) {
                    callback();
                }
            }, { once: true });
        });
    }

    const autoLabelByPosition = new AutoLabelByPositionComponent({
        listSelector: ".event-block:not(.hidden)",
        labelSelector: ".event-block__title"
    });

    createDynamicFields({
        placeholderId,
        wrapperSelector: '#blocks-section',
        containerSelector: "#blocks-container",
        fieldSelector: '.event-block',
        addFieldButtonSelector: "#add-block-button",
        removeFieldButtonSelector: ".remove-block-trigger",
        onAddField: (field) => {
            autoLabelByPosition.run();
            setEventBlockValidators(field[0]);
            document.dispatchEvent(new CustomEvent('ajax:loaded', {detail: field[0]}))
            whenBlockDatepickersReady(field[0], () => {
                updateEventEndDateBlocksVisibility();
                updateEventBlocksValidationAttributes();
            });
        },
        onRemoveField: (field) => {
            autoLabelByPosition.run();
            removeEventBlockValidation(field[0])
            calculateEventTimeFrame();
        }
    });

    function updateMultipleBlockRegistrationsVisibility() {
        const multipleBlockRegistrationsSection = document.getElementById('multiple-block-registrations-section');
        if (!multipleBlockRegistrationsSection) return;

        // Check if blocks mode is enabled
        const hasBlocksModeEnabled = hasBlocksYesRadio && hasBlocksYesRadio.checked;

        // Show section only when blocks mode is enabled, hide otherwise
        if (hasBlocksModeEnabled) {
            multipleBlockRegistrationsSection.classList.remove('hidden');
            // Enable validation for radio buttons
            multipleBlockRegistrationsSection.querySelectorAll('input[type="radio"]').forEach(input => {
                input.setAttribute('required', 'required');
                input.removeAttribute('data-validator-ignore');
            });
        } else {
            multipleBlockRegistrationsSection.classList.add('hidden');
            // Disable validation and clear errors for radio buttons
            multipleBlockRegistrationsSection.querySelectorAll('input[type="radio"]').forEach(input => {
                input.removeAttribute('required');
                input.setAttribute('data-validator-ignore', '');
                clearValidationErrors(input);
            });
        }
    }

    function clearValidationErrors(input) {
        // Remove error classes from input
        input.classList.remove('is-invalid-input');

        // Remove error message
        const errorElement = document.querySelector(`[data-form-error-for="${input.id}"]`);
        if (errorElement) {
            errorElement.style.display = 'none';
        }

        // Remove error class from parent
        const parent = input.closest('.field');
        if (parent) {
            parent.classList.remove('is-invalid-label');
        }
    }

    function setEventBlocksValidation(validate) {
        blocksContainer.querySelectorAll('.event-block:not(.hidden) [data-validator],[required]').forEach(
            input => {
                if (validate) {
                    input.removeAttribute('data-validator-ignore')
                } else {
                    input.setAttribute('data-validator-ignore', '')
                    // Clear validation errors when disabling validation
                    clearValidationErrors(input);
                }
            });
    }

    function removeEventBlockValidation(block) {
        block.querySelectorAll('[data-validator],[required]').forEach(
            input => {
                input.setAttribute('data-validator-ignore', '');
                clearValidationErrors(input);
            });
    }

    [eventStartAtDateInput, eventEndAtDateInput].forEach(input => input.addEventListener('change', function () {
        updateEventEndDateBlocksVisibility()
    }));

    function onDayEvent() {
        return eventStartAtDateInput.value && eventEndAtDateInput.value && eventStartAtDateInput.value === eventEndAtDateInput.value;
    }

    function setEventBlockRegistrationStartDateValidators(field) {
        const eventBlockStartDatepickerRow = field.querySelector('.event-block__start-date');
        const eventBlockEndDatepickerRow = field.querySelector('.event-block__end-date');

        const setValidators = (datepickerRow, inputName) => {
            datepickerRow.addEventListener('wc-datepicker.ready', e => {
                const datepickerDateInput = datepickerRow.querySelector(`input[id*="${inputName}_date"]`)
                const datepickerTimeInput = datepickerRow.querySelector(`input[id*="${inputName}_time"]`)
                const validators = ['event_block_overlap', 'event_block_date_range', 'event_block_date_event_range'];
                const inputValidators = (datepickerDateInput.dataset.validator || '').split(' ');
                validators.forEach(validator => {
                    if (!inputValidators.includes(validator)) {
                        inputValidators.push(validator);
                    }
                });
                const datepickerValidators = [...inputValidators, 'date'];
                const timepickerValidators = [...inputValidators, 'hoursMinutes'];
                datepickerDateInput.setAttribute('data-validator', datepickerValidators.join(' ').trim());
                datepickerTimeInput.setAttribute('data-validator', timepickerValidators.join(' ').trim());
                syncFormValidatorInputs(offerEventForm);
            }, {once: true});
        }

        setValidators(eventBlockStartDatepickerRow, 'start_at');
        setValidators(eventBlockEndDatepickerRow, 'end_at');

    }

    function setEventBlockValidators(field) {
        setEventBlockRegistrationStartDateValidators(field);
    }

    const duplicateBlockSelector = '.duplicate-block-btn';
    const eventBlockSelector = '.event-block';

    $(document).on('click', duplicateBlockSelector, (e) => {
        duplicateBlock($(e.target).closest(eventBlockSelector)[0]);
    })

    let blockCounter = 0;

    // Add event listeners to radio buttons
    if (hasBlocksNoRadio) {
        updateSingleEventInputsValidators(true);
        hasBlocksNoRadio.addEventListener('change', function () {
            if (this.checked) {
                toggleSections();
                updateSingleEventInputsValidators(true);
                setEventBlocksValidation(false);
                updateMultipleBlockRegistrationsVisibility();
            }
        });
        if (hasBlocksNoRadio.checked) {
            updateSingleEventInputsValidators(true);
            setEventBlocksValidation(false);
            updateMultipleBlockRegistrationsVisibility();
        }
    }

    if (hasBlocksYesRadio) {
        hasBlocksYesRadio.addEventListener('change', function () {
            if (this.checked) {
                toggleSections();
                updateSingleEventInputsValidators(false);
                setEventBlocksValidation(true);
                updateMultipleBlockRegistrationsVisibility();
            }
        });
        if (hasBlocksYesRadio.checked) {
            updateSingleEventInputsValidators(false);
            setEventBlocksValidation(true);
            updateMultipleBlockRegistrationsVisibility();
        }
    }

    // Function to toggle sections visibility
    function toggleSections() {
        const hasBlocks = hasBlocksYesRadio && hasBlocksYesRadio.checked;

        if (noBlocksSection) {
            noBlocksSection.classList.toggle('hidden', hasBlocks);
        }

        if (blocksSection) {
            blocksSection.classList.toggle('hidden', !hasBlocks);
        }

        // Calculate event time frame when switching to blocks
        if (hasBlocks) {
            calculateEventTimeFrame();
        }
    }

    function updateSingleEventInputsValidators(validate) {
        singleEventBlockContainer.querySelectorAll('input:not([type="time"])').forEach(input => {
            if (validate) {
                input.setAttribute('required', '')
                input.removeAttribute('data-validator-ignore')
            } else {
                input.removeAttribute('required')
                input.setAttribute('data-validator-ignore', '')
                // Clear validation errors
                clearValidationErrors(input);
            }
        });
    }

    function validateSingleEventTime() {
        if (!singleEventBlockContainer) return true;

        const startTimeInput = singleEventBlockContainer.querySelector('input[name="offer_event[start_time]"]');
        const endTimeInput = singleEventBlockContainer.querySelector('input[name="offer_event[end_time]"]');

        if (!startTimeInput || !endTimeInput) return true;

        const startTime = startTimeInput.value;
        const endTime = endTimeInput.value;

        // If either field is empty, let the required validation handle it
        if (!startTime || !endTime) return true;

        // Parse times (format HH:MM)
        const startParts = startTime.split(':');
        const endParts = endTime.split(':');

        if (startParts.length !== 2 || endParts.length !== 2) return true;

        const startMinutes = parseInt(startParts[0]) * 60 + parseInt(startParts[1]);
        const endMinutes = parseInt(endParts[0]) * 60 + parseInt(endParts[1]);

        // Check if end time is after start time
        if (endMinutes <= startMinutes) {
            // Show error on end time field
            endTimeInput.classList.add('is-invalid-input');
            const errorElement = document.querySelector(`[data-form-error-for="${endTimeInput.id}"]`);
            if (errorElement) {
                errorElement.textContent = 'Czas zakończenia musi być późniejszy niż czas rozpoczęcia';
                errorElement.style.display = 'block';
            }
            return false;
        }

        // Clear error if validation passes
        endTimeInput.classList.remove('is-invalid-input');
        const errorElement = document.querySelector(`[data-form-error-for="${endTimeInput.id}"]`);
        if (errorElement) {
            errorElement.style.display = 'none';
        }

        return true;
    }

    function calculateEventTimeFrame() {

        const blocks = document.querySelectorAll('.block-fields:not(.hidden)');
        const startDateInput = document.querySelector('input[name="offer_event[start_date]"]');
        const endDateInput = document.querySelector('input[name="offer_event[end_date]"]');

        if (blocks.length === 0 || !startDateInput || !endDateInput) {
            return;
        }

        let earliestStart = null;
        let latestEnd = null;

        blocks.forEach(block => {
            // Skip blocks marked for destruction
            const destroyInput = block.querySelector('input[name*="[deleted]"]');
            if (destroyInput && destroyInput.value === 'true') {
                return;
            }

            const startAtInput = block.querySelector('input[name*="[start_at]"]');
            const endAtInput = block.querySelector('input[name*="[end_at]"]');

            if (startAtInput && startAtInput.value) {
                const startTime = new Date(startAtInput.value);
                if (!earliestStart || startTime < earliestStart) {
                    earliestStart = startTime;
                }
            }

            if (endAtInput && endAtInput.value) {
                const endTime = new Date(endAtInput.value);
                if (!latestEnd || endTime > latestEnd) {
                    latestEnd = endTime;
                }
            }
        });
    }

    function bindTimeChangeEvents(blockElement) {
        const startAtInput = blockElement.querySelector('input[name*="[start_at]"]');
        const endAtInput = blockElement.querySelector('input[name*="[end_at]"]');

        if (startAtInput) {
            startAtInput.addEventListener('change', function () {
                if (validateBlockDates(blockElement)) {
                    calculateEventTimeFrame();
                }
            });
        }

        if (endAtInput) {
            endAtInput.addEventListener('change', function () {
                if (validateBlockDates(blockElement)) {
                    calculateEventTimeFrame();
                }
            });
        }
    }

    function eventInProgress() {
        const startDateInput = document.querySelector('#offer_event_start_date');
        const endDateInput = document.querySelector('#offer_event_end_date');

        if (!startDateInput || !endDateInput) {
            return false;
        }

        const now = new Date();
        const startDate = new Date(startDateInput.value);
        const endDate = new Date(endDateInput.value);

        return now >= startDate && now <= endDate;
    }

    function validateBlockDates(blockElement) {
        const startAtInput = blockElement.querySelector('input[name*="[start_at]"]');
        const endAtInput = blockElement.querySelector('input[name*="[end_at]"]');

        if (!startAtInput || !endAtInput) {
            return true;
        }

        const now = new Date();
        const startAt = new Date(startAtInput.value);
        const endAt = new Date(endAtInput.value);

        // Check if dates are not in the past
        if (startAt < now || endAt < now) {
            alert(I18n.t('decidim.volunteering.offers.admin.offer_event_blocks.dates_cannot_be_in_past'));
            return false;
        }

        // Check if block dates are within event dates
        const eventStartDate = document.querySelector('#offer_event_start_date');
        const eventEndDate = document.querySelector('#offer_event_end_date');

        if (eventStartDate && eventEndDate) {
            const eventStart = new Date(eventStartDate.value);
            const eventEnd = new Date(eventEndDate.value);

            if (startAt < eventStart || endAt > eventEnd) {
                alert(I18n.t('decidim.volunteering.offers.admin.offer_event_blocks.dates_must_be_within_event_dates'));
                return false;
            }
        }

        return true;
    }

    function validateEventDates() {
        const startDateInput = document.querySelector('#offer_event_start_date');
        const endDateInput = document.querySelector('#offer_event_end_date');

        if (!startDateInput || !endDateInput) {
            return true;
        }

        const now = new Date();
        const startDate = new Date(startDateInput.value);
        const endDate = new Date(endDateInput.value);

        // Check if dates are not in the past
        if (startDate < now || endDate < now) {
            // alert(I18n.t('decidim.volunteering.offers.admin.offer_events.dates_cannot_be_in_past'));
            return false;
        }

        return true;
    }

    function datesDiffInMinutes(startDate, endDate) {
        return (endDate - startDate) / 60000;
    }

    function parseDate(date) {
        const parsedDate = Date.parse(date);
        return !isNaN(parsedDate) ? new Date(parsedDate) : null;
    }

    function updateDatePickerInputs(newBlock, sourceBlock, startTime = null) {
        const newBlockStartAtInput = newBlock.querySelector('input[name*="[start_at]"]');
        const newBlockEndAtInput = newBlock.querySelector('input[name*="[end_at]"]');
        const newBlockStartDateInput = newBlock.querySelector(
            '.event-block__start-date .datepicker__date-column input');
        const newBlockStartTimeInput = newBlock.querySelector(
            '.event-block__start-date .datepicker__time-column input');
        const newBlockEndDateInput = newBlock.querySelector('.event-block__end-date .datepicker__date-column input');
        const newBlockEndTimeInput = newBlock.querySelector('.event-block__end-date .datepicker__time-column input');

        const sourceBlockStartAtInput = sourceBlock.querySelector('input[name*="[start_at]"]');
        const sourceBlockEndAtInput = sourceBlock.querySelector('input[name*="[end_at]"]');
        const sourceBlockEndDateInput = sourceBlock.querySelector(
            '.event-block__end-date .datepicker__date-column input');
        const sourceBlockEndTimeInput = sourceBlock.querySelector(
            '.event-block__end-date .datepicker__time-column input');

        const sourceBlockStartAtDate = parseDate(sourceBlockStartAtInput.value);
        const sourceBlockEndAtDate = parseDate(sourceBlockEndAtInput.value);

        newBlockStartAtInput.value = sourceBlockEndAtInput.value;
        newBlockStartDateInput.value = sourceBlockEndDateInput.value;
        newBlockStartTimeInput.value = sourceBlockEndTimeInput.value;

        if (sourceBlockStartAtDate && sourceBlockEndAtDate) {
            const diffInMinutes = datesDiffInMinutes(sourceBlockStartAtDate, sourceBlockEndAtDate);
            if (startTime) {
              sourceBlockStartAtDate.setTime(startTime.getTime());
              sourceBlockEndAtDate.setMinutes(sourceBlockStartAtDate.getMinutes() + diffInMinutes);
              newBlockStartAtInput.value = dateToInputFormat(sourceBlockStartAtDate);
              newBlockStartDateInput.value = displayDate(startTime, formats);
              newBlockStartTimeInput.value = displayTime(startTime);
            }

            const newBlockEndAtDate = new Date(newBlockStartAtInput.value)
            newBlockEndAtDate.setMinutes(newBlockEndAtDate.getMinutes() + diffInMinutes);

            newBlockEndAtInput.value = dateToInputFormat(newBlockEndAtDate);
            newBlockEndDateInput.value = displayDate(newBlockEndAtDate, formats);
            newBlockEndTimeInput.value = displayTime(newBlockEndAtDate);
        }
        [newBlockStartDateInput, newBlockStartTimeInput, newBlockEndDateInput, newBlockEndTimeInput]
            .forEach(input => input.dispatchEvent(new Event('keyup')));
    }

    function getNextClosestStartDate(sourceBlock) {
      let blockStartAt = getBlockStartDateInput(sourceBlock);
      let blockEndAt = getBlockEndDateInput(sourceBlock);
      if (!blockStartAt || !blockEndAt) {
        return null;
      }
      const blockDuration = getBlockDurationInSeconds(blockStartAt, blockEndAt);
      let newBlockStartAt;
      let newBlockEndAt;
      const blocksContainer = sourceBlock.parentElement;
      const blocks = [...blocksContainer.children]
        .filter(block => {
          const currentBlockStartAtDate = getBlockStartDateInput(block);
          const currentBlockEndAtDate = getBlockEndDateInput(block);
          const isVisible = !block.classList.contains('hidden');
          const hasDates = currentBlockStartAtDate && currentBlockEndAtDate;
          return isVisible && hasDates && currentBlockStartAtDate >= blockStartAt;
        })
        .sort((first, second) => {
          const firstBlockStartAtDate = getBlockStartDateInput(first);
          const secondBlockStartAtDate = getBlockStartDateInput(second);
          return firstBlockStartAtDate > secondBlockStartAtDate ? 1 : firstBlockStartAtDate < secondBlockStartAtDate ? -1 : 0;
        });

      const isOverlappingBlock = (startDate, endDate, blocks) => {
        return blocks.some(block => {
          const blockStartAtDate = getBlockStartDateInput(block);
          const blockEndAtDate = getBlockEndDateInput(block);

          return startDate <= blockStartAtDate && endDate >= blockEndAtDate
            || startDate < blockStartAtDate && endDate > blockStartAtDate
            || startDate > blockStartAtDate && startDate < blockEndAtDate;
        });
      }
      const startDateBlock = blocks.find(block => {
        const currentBlockEndAtDate = getBlockEndDateInput(block);
        newBlockStartAt = new Date(currentBlockEndAtDate);
        newBlockEndAt = new Date(newBlockStartAt);
        newBlockEndAt.setTime(newBlockEndAt.getTime() + blockDuration);
        const overlappingBlock = isOverlappingBlock(newBlockStartAt, newBlockEndAt, blocks)
        if (!overlappingBlock) {
          return block;
        }
      });

      if (startDateBlock) {
        return getBlockEndDateInput(startDateBlock)
      }
      return null;
    }

  /**
   *
   * @param startDate {Date}
   * @param endDate {Date}
   * @returns {number}
   */
    function getBlockDurationInSeconds(startDate, endDate) {
      if (!startDate || !endDate) {
        return 0;
      }
      return endDate.getTime() - startDate.getTime();
    }

    function getBlockStartDateInput(block) {
      return getInputDate(block.querySelector('input[name*="[start_at]"]'));
    }

    function getBlockEndDateInput(block) {
      return getInputDate(block.querySelector('input[name*="[end_at]"]'));
    }

  /**
   * Get input date value.
   * @param input {HTMLInputElement}
   * @returns {Date|null}
   */
  function getInputDate(input) {
      if (!input) {
        return null;
      }
      const { value } = input;
      const date = new Date(Date.parse(value));
      if (isNaN(date)) {
        return null;
      }
      return date;
    }

    function duplicateBlock(sourceBlock) {

        // Get values from source block
        const titleInputs = sourceBlock.querySelectorAll('input[name*="title_"]');
        const endAtInput = sourceBlock.querySelector('input[name*="[end_at]"]');
        const capacityInput = sourceBlock.querySelector('input[name*="[capacity]"]');

        // Create new block
        addBlockButton.click();

        // Get the newly created block
        const newBlock = blocksContainer.lastElementChild;

        const startDate = getNextClosestStartDate(sourceBlock);
        const newTitleInputs = newBlock.querySelectorAll('input[name*="title_"]');
        const newCapacityInput = newBlock.querySelector('input[name*="[capacity]"]');

        // Copy title values for all languages
        titleInputs.forEach((input, index) => {
            if (newTitleInputs[index]) {
                newTitleInputs[index].value = input.value;
            }
        });

        // Copy capacity
        if (capacityInput && newCapacityInput) {
            newCapacityInput.value = capacityInput.value;
        }

        whenBlockDatepickersReady(newBlock, () => {
            updateDatePickerInputs(newBlock, sourceBlock, startDate);
            updateEventEndDateBlocksVisibility();
            updateEventBlocksValidationAttributes();
        });
    }

    function checkEventBlockDateInputsGroupValidation(input) {
        if (eventBlockBulkValidation) {
            return;
        }
        const isDateInputsGroup = input.closest('.event-block__date');
        const fieldsGroup = input.closest('.event-block__group');
        if (!fieldsGroup || !isDateInputsGroup) {
            eventBlockBulkValidation = false;
            return;
        }
        eventBlockBulkValidation = true;
        const dateFields = [...fieldsGroup.querySelectorAll('.event-block__date .datepicker__datepicker-row input[type="text"]')];
        const isEmptyInput = dateFields.some(dateInput => !dateInput.value);
        if (isEmptyInput) {
            eventBlockBulkValidation = false;
            return;
        }
        dateFields.forEach(dateInput => formValidator.validateSingleInput(dateInput))
        eventBlockBulkValidation = false;
    }

    function initRemovingBlockWithRegisteredUsers() {
        const blockDeleteConfirmButton = document.getElementById('confirm-block-delete-button');
        const blocks = [...blocksContainer.querySelectorAll('[data-event-registrations-count]')].filter(block => parseInt(block.dataset.eventRegistrationsCount) > 0);
        let blockRemove = null;

        blocks.forEach(block => {
            const removeBlockButton = block.querySelector('.remove-block-btn');
            removeBlockButton.classList.remove('remove-block-trigger');
            removeBlockButton.setAttribute('data-dialog-open', 'deleted-event-block-dialog');
        })

        blockDeleteConfirmButton.addEventListener('click', () => {
            blockRemove.classList.add('remove-block-trigger');
            blockRemove.click();
            eventBlockDeleteConfirmationDialog.close();
        })

        $(document).on('click', ".remove-block-btn", event => blockRemove = event.target);
        eventBlockDeleteConfirmationDialog.dialog.addEventListener('close.dialog', () => blockRemove = null);
    }

    // Add validation to event date fields
    const eventStartDate = document.querySelector('#offer_event_start_date');
    const eventEndDate = document.querySelector('#offer_event_end_date');

    if (eventStartDate) {
        eventStartDate.addEventListener('change', validateEventDates);
    }

    if (eventEndDate) {
        eventEndDate.addEventListener('change', validateEventDates);
    }

    // Add validation to single event time fields
    if (singleEventBlockContainer) {
        const startTimeInput = singleEventBlockContainer.querySelector('input[name="offer_event[start_time]"]');
        const endTimeInput = singleEventBlockContainer.querySelector('input[name="offer_event[end_time]"]');

        if (startTimeInput) {
            startTimeInput.addEventListener('change', validateSingleEventTime);
            startTimeInput.addEventListener('blur', validateSingleEventTime);
        }

        if (endTimeInput) {
            endTimeInput.addEventListener('change', validateSingleEventTime);
            endTimeInput.addEventListener('blur', validateSingleEventTime);
        }
    }

    // Add form submission validation
    const form = document.querySelector('#offer_event_form, form[data-offer-event-form]');
    if (form) {
        form.addEventListener('submit', function (e) {
            if (!validateEventDates()) {
                e.preventDefault();
                return false;
            }

            // Validate single event time if in no-blocks mode
            const hasBlocksNo = hasBlocksNoRadio && hasBlocksNoRadio.checked;
            if (hasBlocksNo && !validateSingleEventTime()) {
                e.preventDefault();
                return false;
            }

            // Validate all blocks
            const blocks = document.querySelectorAll('.offer-event-block, .block-fields');
            for (let block of blocks) {
                if (!validateBlockDates(block)) {
                    e.preventDefault();
                    return false;
                }
            }
        });
    }

    updateRepeatableFieldTabIds(blocksContainer);
    updateEventEndDateBlocksVisibility();
    updateEventBlocksValidationAttributes();
    updateMultipleBlockRegistrationsVisibility();

    // Load existing blocks if they exist
    loadExistingBlocks();

    function loadExistingBlocks() {
        const existingBlocks = document.querySelectorAll('.block-fields');

        // Initialize blockCounter based on existing blocks
        blockCounter = existingBlocks.length;

        existingBlocks.forEach((block) => {
            block.classList.contains('hidden') && removeEventBlockValidation(block);
            bindTimeChangeEvents(block);
            whenBlockDatepickersReady(block, () => {
                updateEventEndDateBlocksVisibility();
            });
        });

        // Calculate initial time frame if we have blocks
        if (existingBlocks.length > 0 && hasBlocksYesRadio && hasBlocksYesRadio.checked) {
            calculateEventTimeFrame();
        }
    }
});
