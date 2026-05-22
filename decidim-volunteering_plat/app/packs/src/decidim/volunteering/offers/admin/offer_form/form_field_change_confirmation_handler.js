class FormFieldChangeConfirmationHandler {

  actionConfirmed = false;

  /**
   *
   * @private
   */
  confirmDialog = Decidim.currentDialogs['field-change-confirm-modal'];

  confirmButtonSelector = '#confirm-field-change-button';

  /**
   *
   * @type {Function|null}
   */
  confirmAction = null;

  /**
   *
   * @type {HTMLElement|null}
   */
  currentElement = null;

  /**
   * @type { HTMLElement }
   */
  rootElement;

  pendingConfirmation = false;

  elementsSelectionMap = new Map();

  constructor(options = {}) {
    this.options = options;
    this.rootElement = document.querySelector(options.rootElementSelector);
    this.bindEvents();
    this.initializeEvents();
  }

  bindEvents() {
    this.handleCloseDialog = this.handleCloseDialog.bind(this);
    this.handleConfirm = this.handleConfirm.bind(this);
    this.handleElementClick = this.handleElementClick.bind(this);
  }

  initializeEvents() {
    this.confirmDialog.dialog.querySelector(this.confirmButtonSelector).addEventListener('click', this.handleConfirm);
    this.confirmDialog.dialog.addEventListener('close.dialog', this.handleCloseDialog);
    this.rootElement.addEventListener('click', this.handleElementClick);
  }

  showConfirmation() {
    this.confirmDialog.open();
  }

  handleElementClick(event) {
    const element = event.target;
    const listenedElement = this.options.listenElements instanceof Function ? this.options.listenElements(element) : false;
    if (!listenedElement || !element.closest(this.options.rootElementSelector)) {
      return;
    }

    const showConfirmation = this.options.showConfirmationCondition instanceof Function
      ? this.options.showConfirmationCondition(event)
      : false
    const previousElementSelection = this.getElementLastSelection(element) !== element.checked;
    if (!showConfirmation || element === this.currentElement && !previousElementSelection) {
      this.currentElement = element;
      this.createElementSelectionSnapshot(element);
      return;
    }

    event.preventDefault();
    event.stopPropagation();

    this.pendingConfirmation = true;

    this.setConfirmAction(element);
    this.showConfirmation();
  }

  handleCloseDialog() {
    if (this.pendingConfirmation) {
      if (this.actionConfirmed && this.confirmAction instanceof Function) {
        this.confirmAction();
      }

      if (this.options.onClose instanceof Function) {
        this.options.onClose(this.currentElement);
      }
      this.actionConfirmed = false;
      this.pendingConfirmation = false;
    }
  }

  handleConfirm() {
    if (this.pendingConfirmation) {
      this.actionConfirmed = true;
      this.confirmDialog.close();
    }
  }

  setConfirmAction(element) {
    this.confirmAction = () => {
      this.currentElement = element;
      if (this.currentElement.type === 'checkbox') {
        this.currentElement.checked = !this.currentElement.checked;
        this.currentElement.dispatchEvent(new Event('change', { bubbles: true }));
      } else if (this.currentElement.type === 'radio') {
        this.currentElement.checked = true;
        this.currentElement.dispatchEvent(new Event('change', { bubbles: true }));
      }
      this.createElementSelectionSnapshot(element);
      if (this.options.onConfirm instanceof Function) {
        this.options.onConfirm(this.currentElement);
      }
      this.confirmAction = null;
    }
  }

  /**
   * Creates element selection snapshot.
   * @param element {HTMLInputElement}
   */
  createElementSelectionSnapshot(element) {
    const key = this.createSnapshotKey(element);
    this.elementsSelectionMap.set(key, element.checked)
  }

  /**
   * Gets element last selection.
   * @param element
   * @returns {boolean|undefined}
   */
  getElementLastSelection(element) {
    const key = this.createSnapshotKey(element);
    return this.elementsSelectionMap.get(key);
  }

  /**
   * Creates name for element selection snapshot.
   * @param element {HTMLInputElement}
   * @returns {string}
   */
  createSnapshotKey(element) {
    return `${element.name}:${element.value}`;
  }
}

export function createFormFieldChangeConfirmationHandler(options = {}) {
  return new FormFieldChangeConfirmationHandler(options);
}