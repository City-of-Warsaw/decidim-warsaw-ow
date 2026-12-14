import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';
import TargetGroupRecipientsPreview from 'src/decidim/volunteering/offers/admin/target_group_recipients_preview';

class DocumentGenerationFormController {
  constructor(form) {
    this.form = form;
    this.previewUrl = form.dataset.recipientsPreviewUrl;

    this.selectionModeRadios = document.getElementById('selection-mode-radios');
    this.criteriaSection = document.getElementById('criteria-section');
    this.peopleSection = document.getElementById('people-section');
    this.statusRadios = document.getElementById('application-status-radios');
    this.acceptedFiltersSection = document.getElementById('accepted-filters-section');
    this.recipientsSummary = document.getElementById('recipients-summary');
    this.searchInput = document.getElementById('volunteer-search');
    this.selectAllCheckbox = document.getElementById('js-document-generation-select-all');
    this.volunteerRows = this.peopleSection
      ? this.peopleSection.querySelectorAll('table tbody tr')
      : [];
    this.expiryDateInput = this.form.querySelector('input[name*="[expiry_date]"]');
    this.submitButton = document.getElementById('generate-documents-button');
    this.lastPreviewState = this.recipientsSummary?.dataset.state || null;

    this.initializeRecipientsPreview();
    this.bindEvents();
    this.syncVisibility();
    this.syncSelectAllState();
    this.recipientsPreview?.update();
    this.syncSubmitButton();
  }

  initializeRecipientsPreview() {
    if (!this.recipientsSummary || !this.previewUrl) {
      return;
    }

    this.recipientsSummary.dataset.previewUrl = this.previewUrl;
    this.recipientsPreview = new TargetGroupRecipientsPreview(this.recipientsSummary, {
      shouldSkipUpdate: () => this.selectedValue('selection_mode') !== 'criteria',
      buildQueryParams: () => ({
        application_status: this.selectedValue('application_status'),
        position_ids: this.collectCheckedValues('position_ids'),
        task_team_ids: this.collectCheckedValues('task_team_ids')
      }),
      getLocalPreview: () => null
    });

    const originalRenderPreview = this.recipientsPreview.renderPreview.bind(this.recipientsPreview);
    this.recipientsPreview.renderPreview = (preview) => {
      this.lastPreviewState = preview.state;
      this.applySummaryState(preview.state);
      originalRenderPreview(preview);
      this.syncSubmitButton();
    };
  }

  bindEvents() {
    if (this.selectionModeRadios) {
      this.selectionModeRadios.addEventListener('change', (event) => {
        if (event.target.type !== 'radio') {
          return;
        }

        this.syncVisibility();
        if (event.target.value === 'people') {
          this.clearCriteriaSelections();
        } else {
          this.clearPeopleSelections();
          this.lastPreviewState = null;
        }
        this.recipientsPreview?.update();
        this.syncSubmitButton();
      });
    }

    if (this.statusRadios) {
      this.statusRadios.addEventListener('change', (event) => {
        if (event.target.type !== 'radio') {
          return;
        }

        this.syncVisibility();
        if (event.target.value !== 'accepted') {
          this.clearAcceptedFilters();
        }
        this.recipientsPreview?.update();
      });
    }

    if (this.acceptedFiltersSection) {
      this.acceptedFiltersSection.addEventListener('change', (event) => {
        if (event.target.type === 'checkbox') {
          this.recipientsPreview?.update();
        }
      });
    }

    if (this.searchInput) {
      this.searchInput.addEventListener('input', (event) => this.volunteerSearch(event.target.value));
    }

    if (this.selectAllCheckbox) {
      this.selectAllCheckbox.addEventListener('change', (event) => {
        this.toggleVisibleVolunteerCheckboxes(event.target.checked);
        this.syncSubmitButton();
      });
    }

    if (this.peopleSection) {
      this.peopleSection.addEventListener('change', (event) => {
        if (event.target.classList.contains('js-check-all-members')) {
          this.syncSelectAllState();
          this.syncSubmitButton();
        }
      });
    }

    if (this.expiryDateInput) {
      this.expiryDateInput.addEventListener('change', () => this.validateExpiryDate());
      this.expiryDateInput.addEventListener('blur', () => this.validateExpiryDate());
    }

    this.form.addEventListener('submit', (event) => {
      if (!this.validateExpiryDate()) {
        event.preventDefault();
      }
    });
  }

  syncVisibility() {
    const selectionMode = this.selectedValue('selection_mode');
    const applicationStatus = this.selectedValue('application_status');
    const criteriaSelected = selectionMode === 'criteria';
    const peopleSelected = selectionMode === 'people';
    const acceptedSelected = applicationStatus === 'accepted';

    this.toggleHidden(this.criteriaSection, !criteriaSelected);
    this.toggleHidden(this.peopleSection, !peopleSelected);
    this.toggleHidden(this.acceptedFiltersSection, !(criteriaSelected && acceptedSelected));
  }

  selectedValue(fieldName) {
    const checked = this.form.querySelector(`input[name*="[${fieldName}]"]:checked`);
    return checked ? checked.value : null;
  }

  collectCheckedValues(fieldName) {
    return [...this.form.querySelectorAll(`input[type="checkbox"][name*="[${fieldName}]"]:checked`)]
      .map((checkbox) => checkbox.value);
  }

  toggleHidden(element, hidden) {
    if (!element) {
      return;
    }

    element.classList.toggle('hidden', hidden);
  }

  clearCriteriaSelections() {
    this.form.querySelectorAll('input[name*="[application_status]"]').forEach((input) => {
      input.checked = false;
    });
    this.clearAcceptedFilters();
  }

  clearAcceptedFilters() {
    if (!this.acceptedFiltersSection) {
      return;
    }

    this.acceptedFiltersSection.querySelectorAll('input[type="checkbox"]').forEach((checkbox) => {
      checkbox.checked = false;
    });
  }

  clearPeopleSelections() {
    if (!this.peopleSection) {
      return;
    }

    this.peopleSection.querySelectorAll('input[type="checkbox"]').forEach((checkbox) => {
      checkbox.checked = false;
    });

    if (this.selectAllCheckbox) {
      this.selectAllCheckbox.indeterminate = false;
    }

    if (this.searchInput) {
      this.searchInput.value = '';
      this.volunteerSearch('');
    } else {
      this.syncSelectAllState();
    }
  }

  visibleVolunteerCheckboxes() {
    return [...this.volunteerRows]
      .filter((row) => !row.classList.contains('hidden'))
      .map((row) => row.querySelector('.js-check-all-members'))
      .filter(Boolean);
  }

  toggleVisibleVolunteerCheckboxes(checked) {
    this.visibleVolunteerCheckboxes().forEach((checkbox) => {
      checkbox.checked = checked;
    });
    this.syncSelectAllState();
  }

  syncSelectAllState() {
    if (!this.selectAllCheckbox) {
      return;
    }

    const checkboxes = this.visibleVolunteerCheckboxes();
    if (checkboxes.length === 0) {
      this.selectAllCheckbox.checked = false;
      this.selectAllCheckbox.indeterminate = false;
      return;
    }

    const selectedCount = checkboxes.filter((checkbox) => checkbox.checked).length;
    this.selectAllCheckbox.checked = selectedCount === checkboxes.length;
    this.selectAllCheckbox.indeterminate = selectedCount > 0 && selectedCount < checkboxes.length;
  }

  volunteerSearch(value) {
    const searchTerm = value.toLowerCase();

    this.volunteerRows.forEach((row) => {
      if (!row.dataset.name) {
        return;
      }

      const name = row.dataset.name.toLowerCase();
      row.classList.toggle('hidden', !name.includes(searchTerm));
    });

    this.syncSelectAllState();
  }

  applySummaryState(state) {
    if (!this.recipientsSummary) {
      return;
    }

    const ready = state === 'ready';
    this.recipientsSummary.dataset.state = state || '';
    this.recipientsSummary.classList.toggle('border-success-200', ready);
    this.recipientsSummary.classList.toggle('bg-success-25', ready);
    this.recipientsSummary.classList.toggle('bg-success-50', ready);
    this.recipientsSummary.classList.toggle('text-success-800', ready);
    this.recipientsSummary.classList.toggle('border-error-200', !ready);
    this.recipientsSummary.classList.toggle('bg-error-50', !ready);
    this.recipientsSummary.classList.toggle('bg-error-100', !ready);
    this.recipientsSummary.classList.toggle('text-error-800', !ready);
  }

  selectedPeopleCount() {
    if (!this.peopleSection) {
      return 0;
    }

    return this.peopleSection.querySelectorAll('.js-check-all-members:checked').length;
  }

  hasRecipients() {
    const mode = this.selectedValue('selection_mode');
    if (mode === 'people') {
      return this.selectedPeopleCount() > 0;
    }

    return this.lastPreviewState === 'ready';
  }

  syncSubmitButton() {
    if (!this.submitButton) {
      return;
    }

    const enabled = this.hasRecipients();
    this.submitButton.disabled = !enabled;
    const tooltipElement = this.submitButton.closest('[data-controller="tooltip"]');
    if (tooltipElement) {
      tooltipElement.setAttribute('data-tooltip-disabled', enabled.toString());
    }
  }

  validateExpiryDate() {
    if (!this.expiryDateInput || !this.expiryDateInput.value) {
      this.clearExpiryDateError();
      return true;
    }

    const selectedDate = new Date(this.expiryDateInput.value);
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    selectedDate.setHours(0, 0, 0, 0);

    if (selectedDate < today) {
      this.showExpiryDateError();
      return false;
    }

    this.clearExpiryDateError();
    return true;
  }

  showExpiryDateError() {
    this.clearExpiryDateError();

    const errorMessage = document.createElement('div');
    errorMessage.className = 'form-error';
    errorMessage.id = 'expiry-date-error';
    errorMessage.textContent = 'Data wygaśnięcia nie może być z przeszłości';

    const expiryDateContainer = this.expiryDateInput.closest('.row.column') || this.expiryDateInput.parentElement;
    expiryDateContainer.appendChild(errorMessage);
    this.expiryDateInput.classList.add('is-invalid-input');
  }

  clearExpiryDateError() {
    const existingError = document.getElementById('expiry-date-error');
    if (existingError) {
      existingError.remove();
    }

    if (this.expiryDateInput) {
      this.expiryDateInput.classList.remove('is-invalid-input');
    }
  }
}

$(() => {
  const form = document.querySelector('#document-generation-form');
  if (!form) {
    return;
  }

  createFormSubmitGuard(form, { formActionsRoot: '.form-actions' });
  new DocumentGenerationFormController(form);
});
