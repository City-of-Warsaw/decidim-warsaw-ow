export class OfferFormHandler {

  /**
   * @protected
   */
  form = document.getElementById('offer-form');

  /**
   * @type {Function[]}
   */
  onChangeCallback = [];

  notifyOnChangeSubscribers() {
    this.onChangeCallback.forEach(callback => {
      if (callback instanceof Function) {
        callback();
      }
    })
  }

  registerOnChangeCallback(callback) {
    this.onChangeCallback.push(callback);
  }

  /**
   * @returns {object|undefined}
   */
  getFormValidator() {
    if (!this.formValidator && this.form) {
      this.formValidator = Stimulus.getControllerForElementAndIdentifier(this.form, "form-validator")?.formValidator;
    }
    return this.formValidator;
  }
}