import TargetGroupRecipientsPreview from "./target_group_recipients_preview";

class OfferRepositoryResourceShare {

    constructor() {
        this.initializeElements();
        this.bindEvents();
        this.initListeners();
    }

    init() {
        if (this.repositoryShareRadios) {
            this.repositoryShareRadios.addEventListener('change', this.handleShareChange);
            this.toggleTargetGroups(this.isNarrowSelected());
        }

        if (this.repositoryTargetGroups) {
            this.repositoryTargetGroups.addEventListener('change', this.handleTargetGroupChange);
        }

        this.initializeRecipientsPreview();
        this.initializeInheritedSharePreview();
        this.syncRecipientsSummaryVisibility();
        this.syncInheritedShareSummaryVisibility();
    }

    initializeElements() {
        this.catalogSelect = document.getElementById('catalog-select');
        this.shareOptionsContainer = document.getElementById('share-options-container');
        this.repositoryShareRadios = document.getElementById('repository-share-radios');
        this.repositoryTargetGroups = document.getElementById('repository-target-groups');
        this.recipientsPreviewContainer = document.querySelector('[data-target-group-recipients-preview]');
        this.inheritedSharePreviewContainer = document.querySelector('[data-inherited-catalog-share-preview]');
    }

    initListeners() {
        if (this.catalogSelect) {
            this.catalogSelect.addEventListener('change', this.catalogSelectChangeEventHandler);
        }
    }

    bindEvents() {
        this.catalogSelectChangeEventHandler = this.catalogSelectChangeEventHandler.bind(this);
        this.handleShareChange = this.handleShareChange.bind(this);
        this.handleTargetGroupChange = this.handleTargetGroupChange.bind(this);
    }

    initializeRecipientsPreview() {
        if (!this.recipientsPreviewContainer) {
            return;
        }

        this.recipientsPreview = new TargetGroupRecipientsPreview(this.recipientsPreviewContainer, {
            shouldSkipUpdate: () => this.shouldSkipPreviewUpdate(),
            getLocalPreview: () => {
                if (this.getSelectedShareValue() === 'none') {
                    return {
                        title: this.recipientsPreviewContainer.dataset.noneTitle,
                        description: this.recipientsPreviewContainer.dataset.noneDescription,
                        state: 'ready'
                    };
                }

                return null;
            },
            buildQueryParams: () => ({
                share: this.getSelectedShareValue(),
                position_ids: this.collectCheckedValues('position_ids'),
                task_team_ids: this.collectCheckedValues('task_team_ids'),
                offer_tag_ids: this.collectCheckedValues('offer_tag_ids')
            })
        });

        this.wrapPreviewRenderer(this.recipientsPreview, this.recipientsPreviewContainer);
    }

    initializeInheritedSharePreview() {
        if (!this.inheritedSharePreviewContainer) {
            return;
        }

        this.inheritedSharePreview = new TargetGroupRecipientsPreview(this.inheritedSharePreviewContainer, {
            debounceMs: 0,
            shouldSkipUpdate: () => !this.isCatalogSelected(),
            getLocalPreview: () => this.inheritedShareLocalPreview(),
            buildQueryParams: () => ({
                catalog_id: this.catalogSelect?.value
            })
        });

        this.wrapPreviewRenderer(this.inheritedSharePreview, this.inheritedSharePreviewContainer, {
            afterRender: (renderedPreview) => this.revealInheritedSharePreview(renderedPreview)
        });
    }

    inheritedShareLocalPreview() {
        const option = this.catalogSelect?.selectedOptions?.[0];
        const title = option?.dataset?.inheritedTitle;

        if (!title) {
            return null;
        }

        return {
            title,
            description: option.dataset.inheritedDescription || '',
            state: option.dataset.inheritedState || 'ready'
        };
    }

    wrapPreviewRenderer(preview, container, { afterRender } = {}) {
        const originalRenderPreview = preview.renderPreview.bind(preview);
        preview.renderPreview = (renderedPreview) => {
            this.applySummaryState(container, renderedPreview.state);
            originalRenderPreview(renderedPreview);
            afterRender?.(renderedPreview);
        };
    }

    revealInheritedSharePreview(preview) {
        if (!this.inheritedSharePreviewContainer || !this.isCatalogSelected() || !preview?.title) {
            return;
        }

        this.inheritedSharePreviewContainer.classList.remove('hidden');
    }

    applySummaryState(container, state) {
        if (!container) {
            return;
        }

        const ready = state === 'ready';
        container.dataset.state = state || '';
        container.classList.toggle('border-success-200', ready);
        container.classList.toggle('bg-success-50', ready);
        container.classList.toggle('text-success-800', ready);
        container.classList.toggle('border-error-200', !ready);
        container.classList.toggle('bg-error-50', !ready);
        container.classList.toggle('text-error-800', !ready);
    }

    catalogSelectChangeEventHandler() {
        if (this.shareOptionsContainer) {
            this.shareOptionsContainer.classList.toggle('hidden', this.isCatalogSelected());
        }
        this.clearSelectedShareOptions();
        this.syncRecipientsSummaryVisibility();
        this.syncInheritedShareSummaryVisibility();
    }

    handleShareChange(event) {
        if (event.target.type !== 'radio') {
            return;
        }

        const narrowSelected = event.target.value === 'narrow';
        this.toggleTargetGroups(narrowSelected);

        if (!narrowSelected) {
            this.clearTargetGroupCheckboxes();
        }

        this.syncRecipientsSummaryVisibility();
    }

    handleTargetGroupChange(event) {
        if (event.target.type !== 'checkbox') {
            return;
        }

        this.syncRecipientsSummaryVisibility();
    }

    syncRecipientsSummaryVisibility() {
        if (!this.recipientsPreviewContainer) {
            return;
        }

        const visible = this.isRecipientsSummaryVisible();
        this.recipientsPreviewContainer.classList.toggle('hidden', !visible);

        if (visible) {
            this.recipientsPreview?.update();
        }
    }

    syncInheritedShareSummaryVisibility() {
        if (!this.inheritedSharePreviewContainer) {
            return;
        }

        if (!this.isCatalogSelected()) {
            this.inheritedSharePreviewContainer.classList.add('hidden');
            return;
        }

        this.inheritedSharePreview?.update();
    }

    isCatalogSelected() {
        return Boolean(this.catalogSelect?.value);
    }

    isRecipientsSummaryVisible() {
        if (!this.shareOptionsContainer || this.shareOptionsContainer.classList.contains('hidden')) {
            return false;
        }

        return Boolean(this.getSelectedShareValue());
    }

    isNarrowSelected() {
        if (!this.repositoryShareRadios) {
            return false;
        }

        const selectedRadio = this.repositoryShareRadios.querySelector('input[type="radio"]:checked');
        return selectedRadio?.value === 'narrow';
    }

    getSelectedShareValue() {
        if (!this.repositoryShareRadios) {
            return null;
        }

        const selectedRadio = this.repositoryShareRadios.querySelector('input[type="radio"]:checked');
        return selectedRadio?.value || null;
    }

    toggleTargetGroups(visible) {
        if (!this.repositoryTargetGroups) {
            return;
        }

        this.repositoryTargetGroups.classList.toggle('hidden', !visible);
    }

    clearSelectedShareOptions() {
        if (!this.repositoryShareRadios) {
            return;
        }

        this.repositoryShareRadios.querySelectorAll('input[type="radio"]').forEach(input => {
            input.checked = false;
        });
        this.toggleTargetGroups(false);
        this.clearTargetGroupCheckboxes();
    }

    clearTargetGroupCheckboxes() {
        if (!this.repositoryTargetGroups) {
            return;
        }

        this.repositoryTargetGroups.querySelectorAll('input[type="checkbox"]').forEach(checkbox => {
            checkbox.checked = false;
        });
    }

    shouldSkipPreviewUpdate() {
        return !this.isRecipientsSummaryVisible();
    }

    collectCheckedValues(fieldName) {
        if (!this.repositoryTargetGroups) {
            return [];
        }

        return [...this.repositoryTargetGroups.querySelectorAll(`input[type="checkbox"][name*="${fieldName}"]:checked`)]
            .map((checkbox) => checkbox.value);
    }
}

export default function createOfferRepositoryResourceShare() {
    return new OfferRepositoryResourceShare();
}
