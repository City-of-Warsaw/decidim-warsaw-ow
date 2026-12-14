import TargetGroupRecipientsPreview from 'src/decidim/volunteering/offers/admin/target_group_recipients_preview';

class VolunteerSelectionStore {
  constructor(container) {
    this.container = container;
    this.ids = new Set();

    if (this.container) {
      this.container.querySelectorAll('input[data-volunteer-id]').forEach((input) => {
        this.ids.add(String(input.value));
      });
    }
  }

  has(id) {
    return this.ids.has(String(id));
  }

  add(id) {
    const volunteerId = String(id);
    if (!volunteerId || this.ids.has(volunteerId) || !this.container) {
      return;
    }

    this.ids.add(volunteerId);
    const input = document.createElement('input');
    input.type = 'hidden';
    input.name = 'message[volunteer_ids][]';
    input.value = volunteerId;
    input.dataset.volunteerId = volunteerId;
    this.container.appendChild(input);
  }

  remove(id) {
    const volunteerId = String(id);
    if (!this.ids.has(volunteerId) || !this.container) {
      return;
    }

    this.ids.delete(volunteerId);
    this.container.querySelectorAll(`input[data-volunteer-id="${CSS.escape(volunteerId)}"]`).forEach((input) => {
      input.remove();
    });
  }

  clear() {
    this.ids.clear();
    if (this.container) {
      this.container.innerHTML = '';
    }
  }

  size() {
    return this.ids.size;
  }

  toArray() {
    return [...this.ids];
  }
}

class MessageRecipientsFormController {
  constructor(form) {
    this.form = form;
    this.previewUrl = form.dataset.recipientsPreviewUrl;
    this.availableVolunteersUrl = form.dataset.availableVolunteersUrl;
    this.selectionModeRadios = document.getElementById('selection-mode-radios');
    this.criteriaSection = document.getElementById('criteria-section');
    this.peopleSection = document.getElementById('people-section');
    this.recipientsSummary = document.getElementById('recipients-summary');
    this.searchInput = document.getElementById('volunteer-search');
    this.selectedCountEl = document.getElementById('selected-volunteers-count');
    this.volunteerSelection = this.peopleSection
      ? this.peopleSection.querySelector('.volunteer-selection')
      : null;
    this.selectionStore = new VolunteerSelectionStore(document.getElementById('selected-volunteer-ids'));
    this.searchDebounceTimer = null;
    this.isLoadingVolunteers = false;
    this.currentSearchQuery = this.searchInput ? this.searchInput.value.trim() : '';
    this.currentPage = 1;
    this.submitButton = document.getElementById('send-message-button');
    this.lastPreviewState = this.recipientsSummary?.dataset.state || null;

    this.initializeRecipientsPreview();
    this.bindEvents();
    this.syncVisibility();
    this.syncCheckboxStates();
    this.updateSelectedCount();
    this.recipientsPreview?.update();
    this.syncSubmitButton();
  }

  volunteersList() {
    return document.getElementById('people-volunteers-list');
  }

  initializeRecipientsPreview() {
    if (!this.recipientsSummary || !this.previewUrl) {
      return;
    }

    this.recipientsSummary.dataset.previewUrl = this.previewUrl;
    this.recipientsPreview = new TargetGroupRecipientsPreview(this.recipientsSummary, {
      shouldSkipUpdate: () => {
        const mode = this.selectedValue('selection_mode');
        return mode !== 'criteria' && mode !== 'all';
      },
      buildQueryParams: () => {
        const selectionMode = this.selectedValue('selection_mode');
        if (selectionMode === 'all') {
          return { selection_mode: 'all' };
        }

        return {
          selection_mode: selectionMode,
          application_statuses: this.collectCheckedValues('application_statuses'),
          position_ids: this.collectCheckedValues('position_ids'),
          task_team_ids: this.collectCheckedValues('task_team_ids'),
          offer_tag_ids: this.collectCheckedValues('offer_tag_ids')
        };
      },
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
        if (event.target.value === 'people' || event.target.value === 'all') {
          this.clearCriteriaSelections();
        }
        if (event.target.value !== 'people') {
          this.clearPeopleSelections();
          this.lastPreviewState = null;
        }
        this.recipientsPreview?.update();
        this.syncSubmitButton();
      });
    }

    if (this.criteriaSection) {
      this.criteriaSection.addEventListener('change', (event) => {
        if (event.target.type === 'checkbox') {
          this.recipientsPreview?.update();
        }
      });
    }

    if (this.searchInput) {
      this.searchInput.addEventListener('input', (event) => {
        const value = event.target.value;
        clearTimeout(this.searchDebounceTimer);
        this.searchDebounceTimer = setTimeout(() => {
          this.currentSearchQuery = value.trim();
          this.loadVolunteers({ page: 1, search: this.currentSearchQuery });
        }, 300);
      });
    }

    if (this.peopleSection) {
      this.peopleSection.addEventListener('change', (event) => {
        if (event.target.classList.contains('js-volunteer-select-all')) {
          this.toggleSelectAllOnPage(event.target.checked);
          return;
        }

        if (!event.target.classList.contains('js-volunteer-checkbox')) {
          return;
        }

        const volunteerId = event.target.dataset.volunteerId || event.target.value;
        if (event.target.checked) {
          this.selectionStore.add(volunteerId);
        } else {
          this.selectionStore.remove(volunteerId);
        }
        this.updateSelectedCount();
        this.syncSelectAllState();
      });

      // Capture phase so we win over Turbo / UJS before navigation starts
      this.peopleSection.addEventListener('click', (event) => {
        const paginationLink = event.target.closest('.js-people-volunteers-pagination a[href]');
        if (!paginationLink) {
          return;
        }

        event.preventDefault();
        event.stopPropagation();
        if (typeof event.stopImmediatePropagation === 'function') {
          event.stopImmediatePropagation();
        }

        const page = this.extractPageFromLink(paginationLink);
        const search = this.extractSearchFromLink(paginationLink);
        this.loadVolunteers({ page, search });
      }, true);
    }
  }

  extractPageFromLink(link) {
    try {
      const url = new URL(link.getAttribute('href'), window.location.origin);
      const pageParam = url.searchParams.get('page');
      if (pageParam) {
        return pageParam;
      }
    } catch (error) {
      // Fall through to text-based detection
    }

    const text = (link.textContent || '').trim();
    if (/^\d+$/.test(text)) {
      return text;
    }

    if (link.getAttribute('rel') === 'next') {
      return String(this.currentPage + 1);
    }

    if (link.getAttribute('rel') === 'prev') {
      return String(Math.max(this.currentPage - 1, 1));
    }

    return '1';
  }

  extractSearchFromLink(link) {
    try {
      const url = new URL(link.getAttribute('href'), window.location.origin);
      if (url.searchParams.has('search')) {
        return url.searchParams.get('search') || '';
      }
    } catch (error) {
      // Keep current search
    }

    return this.currentSearchQuery;
  }

  syncVisibility() {
    const selectionMode = this.selectedValue('selection_mode');
    const allSelected = selectionMode === 'all';
    const criteriaSelected = selectionMode === 'criteria';
    const peopleSelected = selectionMode === 'people';

    this.toggleHidden(this.criteriaSection, !criteriaSelected);
    this.toggleHidden(this.peopleSection, !peopleSelected);
    this.toggleHidden(this.recipientsSummary, !(allSelected || criteriaSelected));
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
    if (!this.criteriaSection) {
      return;
    }

    this.criteriaSection.querySelectorAll('input[type="checkbox"]').forEach((checkbox) => {
      checkbox.checked = false;
    });
  }

  clearPeopleSelections() {
    this.selectionStore.clear();
    this.syncCheckboxStates();
    this.updateSelectedCount();

    if (this.searchInput) {
      const hadSearch = this.currentSearchQuery.length > 0;
      this.searchInput.value = '';
      this.currentSearchQuery = '';
      if (hadSearch) {
        this.loadVolunteers({ page: 1, search: '' });
      }
    }
  }

  syncCheckboxStates() {
    const list = this.volunteersList();
    if (!list) {
      return;
    }

    list.querySelectorAll('.js-volunteer-checkbox').forEach((checkbox) => {
      const volunteerId = checkbox.dataset.volunteerId || checkbox.value;
      checkbox.checked = this.selectionStore.has(volunteerId);
    });
    this.syncSelectAllState();
  }

  pageVolunteerCheckboxes() {
    const list = this.volunteersList();
    if (!list) {
      return [];
    }

    return [...list.querySelectorAll('.js-volunteer-checkbox')];
  }

  toggleSelectAllOnPage(checked) {
    this.pageVolunteerCheckboxes().forEach((checkbox) => {
      const volunteerId = checkbox.dataset.volunteerId || checkbox.value;
      checkbox.checked = checked;
      if (checked) {
        this.selectionStore.add(volunteerId);
      } else {
        this.selectionStore.remove(volunteerId);
      }
    });
    this.updateSelectedCount();
    this.syncSelectAllState();
  }

  syncSelectAllState() {
    const list = this.volunteersList();
    const selectAll = list?.querySelector('.js-volunteer-select-all');
    if (!selectAll) {
      return;
    }

    const checkboxes = this.pageVolunteerCheckboxes();
    if (checkboxes.length === 0) {
      selectAll.checked = false;
      selectAll.indeterminate = false;
      return;
    }

    const selectedCount = checkboxes.filter((checkbox) => checkbox.checked).length;
    selectAll.checked = selectedCount === checkboxes.length;
    selectAll.indeterminate = selectedCount > 0 && selectedCount < checkboxes.length;
  }

  updateSelectedCount() {
    if (!this.selectedCountEl || !this.volunteerSelection) {
      this.syncSubmitButton();
      return;
    }

    const count = this.selectionStore.size();
    const template = this.volunteerSelection.dataset.selectedCountTemplate || 'Selected: %{count}';
    this.selectedCountEl.dataset.count = String(count);
    this.selectedCountEl.textContent = template.replace('%{count}', String(count));
    this.syncSubmitButton();
  }

  async loadVolunteers({ page = 1, search = '' } = {}) {
    const list = this.volunteersList();
    if (!this.availableVolunteersUrl || !list || this.isLoadingVolunteers) {
      return;
    }

    this.isLoadingVolunteers = true;
    list.setAttribute('aria-busy', 'true');
    this.setLoadingState(true);

    try {
      const url = new URL(this.availableVolunteersUrl, window.location.origin);
      url.searchParams.set('page', String(page));
      if (search) {
        url.searchParams.set('search', search);
      } else {
        url.searchParams.delete('search');
      }

      this.selectionStore.toArray().forEach((id) => {
        url.searchParams.append('selected_ids[]', id);
      });

      const response = await fetch(url.toString(), {
        headers: {
          Accept: 'text/html',
          'X-Requested-With': 'XMLHttpRequest'
        },
        credentials: 'same-origin',
        cache: 'no-store'
      });

      if (!response.ok) {
        throw new Error(`Failed to load volunteers: ${response.status}`);
      }

      const html = await response.text();
      list.innerHTML = html;
      this.currentPage = Number(page) || 1;
      this.currentSearchQuery = search;
      this.syncCheckboxStates();
    } catch (error) {
      console.error(error);
    } finally {
      this.isLoadingVolunteers = false;
      list.removeAttribute('aria-busy');
      this.setLoadingState(false);
    }
  }

  setLoadingState(isLoading) {
    const loading = document.getElementById('people-volunteers-loading');
    const wrapper = document.getElementById('people-volunteers-list-wrapper');
    if (loading) {
      loading.classList.toggle('hidden', !isLoading);
      loading.setAttribute('aria-hidden', isLoading ? 'false' : 'true');
    }
    if (wrapper) {
      wrapper.classList.toggle('pointer-events-none', isLoading);
    }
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

  hasRecipients() {
    const mode = this.selectedValue('selection_mode');
    if (mode === 'people') {
      return this.selectionStore.size() > 0;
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
}

$(() => {
  const form = document.querySelector('#offer-message-form');
  if (!form) {
    return;
  }

  new MessageRecipientsFormController(form);
});
