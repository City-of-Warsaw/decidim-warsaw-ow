class FormChangeHandler {

  /**
   * @private
   * @property
   * @type { HTMLFormElement }
   */
  formElement;

  initialFormState;

  constructor(formElement, options = {}) {
    this.formElement = formElement;
    this.options = options;
    this.initialFormState = this.getFormValues();

    this.bind();
    this.initializeListeners();
  }

  hasChanged() {
    return this.initialFormState !== this.getFormValues();
  }

  getFormValues() {
    const fd = new FormData(this.formElement);

    const entries = [...fd.entries()]
      .filter(([key]) => {
        if (this.options.selectFields instanceof Function) {
          return this.options.selectFields(key)
        }
        return true;
      })
      .map(([key, value]) => [key, value instanceof File ? `${value.name}:${value.size}:${value.type}` : String(value)])
      .sort(([firstKey, firstValue], [secondKey, secondValue
      ]) => (firstKey === secondKey ? firstValue.localeCompare(secondValue) : firstKey.localeCompare(secondKey)));

    return JSON.stringify(entries);
  }

  bind() {
    this.handleFormChange = this.handleFormChange.bind(this);
  }

  initializeListeners() {
    this.formElement.addEventListener('change', this.handleFormChange, { capture: true });
    this.formElement.addEventListener('input', this.handleFormChange, { capture: true });
    new MutationObserver(() => this.emitOnChangeEvent()).observe(this.formElement, { childList: true, subtree: true });
  }

  handleFormChange(event) {
    const { target } = event;
    if (!(target instanceof HTMLInputElement) &&
      !(target instanceof HTMLSelectElement) &&
      !(target instanceof HTMLTextAreaElement)) return;

    this.emitOnChangeEvent();
  }

  emitOnChangeEvent() {
    if (this.options.onChange instanceof Function) {
      this.options.onChange(this.hasChanged());
    }
  }
}

export default FormChangeHandler;

export function createFormChangeHandler(formElement, options = {}) {
  return new FormChangeHandler(formElement, options);
}
