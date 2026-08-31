export default class TargetGroupRecipientsPreview {
    constructor(container, options = {}) {
        this.container = container;
        this.previewUrl = container.dataset.previewUrl;
        this.context = container.dataset.context;
        this.titleElement = container.querySelector('.target-group-recipients-preview__title');
        this.detailsContainer = container.querySelector('.target-group-recipients-preview__details');
        this.descriptionElement = container.querySelector('.target-group-recipients-preview__description');
        this.debounceTimer = null;
        this.debounceMs = options.debounceMs || 300;
        this.shouldSkipUpdate = options.shouldSkipUpdate || (() => false);
        this.buildQueryParams = options.buildQueryParams || (() => ({}));
        this.getLocalPreview = options.getLocalPreview || (() => null);
    }

    bindTo(elements, eventName, handler) {
        if (!elements) {
            return;
        }

        const targets = elements instanceof NodeList ? [...elements] : [elements];
        targets.forEach((element) => element.addEventListener(eventName, handler));
    }

    update() {
        if (this.shouldSkipUpdate()) {
            return;
        }

        clearTimeout(this.debounceTimer);

        const localPreview = this.getLocalPreview();
        if (localPreview) {
            this.renderPreview(localPreview);
            return;
        }

        this.debounceTimer = setTimeout(() => {
            this.fetchPreview();
        }, this.debounceMs);
    }

    renderPreview(preview) {
        if (!this.titleElement) {
            return;
        }

        this.titleElement.textContent = preview.title;
        this.renderDetails(preview);
    }

    renderDetails(preview) {
        if (preview.details?.sections?.length) {
            this.renderStructuredDetails(preview.details);
            return;
        }

        this.renderPlainDescription(preview.description || '');
    }

    renderStructuredDetails(details) {
        this.clearDetailsContainer();

        const detailsElement = document.createElement('div');
        detailsElement.className = 'target-group-recipients-preview__details text-sm mt-1 space-y-3';

        details.sections.forEach((section) => {
            const sectionElement = document.createElement('div');

            const heading = document.createElement('p');
            heading.className = 'font-medium';
            heading.textContent = section.heading;
            sectionElement.appendChild(heading);

            const list = document.createElement('ul');
            list.className = 'list-disc pl-5 mt-1 space-y-1';

            section.items.forEach((item) => {
                const listItem = document.createElement('li');
                listItem.textContent = item;
                list.appendChild(listItem);
            });

            sectionElement.appendChild(list);
            detailsElement.appendChild(sectionElement);
        });

        if (details.footer) {
            const footer = document.createElement('p');
            footer.textContent = details.footer;
            detailsElement.appendChild(footer);
        }

        this.container.appendChild(detailsElement);
        this.detailsContainer = detailsElement;
    }

    renderPlainDescription(description) {
        this.clearDetailsContainer();

        const descriptionElement = document.createElement('p');
        descriptionElement.className = 'text-sm mt-1 target-group-recipients-preview__description';
        descriptionElement.textContent = description;
        this.container.appendChild(descriptionElement);
        this.descriptionElement = descriptionElement;
    }

    clearDetailsContainer() {
        this.detailsContainer?.remove();
        this.detailsContainer = null;
        this.descriptionElement?.remove();
        this.descriptionElement = null;
    }

    renderNonePreview() {
        this.renderPreview({
            title: this.container.dataset.noneTitle,
            description: this.container.dataset.noneDescription
        });
    }

    fetchPreview() {
        if (!this.previewUrl) {
            return;
        }

        const url = new URL(this.previewUrl, window.location.origin);
        const queryParams = this.buildQueryParams();

        Object.entries(queryParams).forEach(([key, value]) => {
            if (Array.isArray(value)) {
                value.forEach((item) => url.searchParams.append(`${key}[]`, item));
                return;
            }

            if (value !== undefined && value !== null && value !== '') {
                url.searchParams.set(key, value);
            }
        });

        fetch(url.toString(), {
            headers: {
                Accept: 'application/json'
            }
        })
            .then((response) => {
                if (!response.ok) {
                    throw new Error(`Preview request failed with status ${response.status}`);
                }

                return response.json();
            })
            .then((preview) => this.renderPreview(preview))
            .catch((error) => {
                console.error('Target group recipients preview error:', error);
            });
    }
}
