import {OfferFormHandler} from "./offer_form_handler";
import {refreshControlValidation, setLocalizedFieldRequired} from "../offer_form_helpers";
import FormValidator from "src/decidim/controllers/form_validator/form_validator"

export const EngagementTimeType = {
  DeterminedIndividually: 'determined_individually',
  ProvideGuidelines: 'provide_guidelines',
}

export class EngagementTimeFormHandler extends OfferFormHandler {

  /**
   * @private
   * @type {HTMLElement}
   */
  rootElement = document.getElementById('engagement-time');

  /**
   * @private
   * @type {HTMLInputElement[]}
   */
  engagementTimeRadioInputs = [...this.rootElement.querySelectorAll('input[type="radio"]')];

  /**
   * @private
   * @type {HTMLElement}
   */
  engagementTimeAdditionalSection = document.getElementById('engagement_additional_section');

  /**
   * @private
   * @type {HTMLTextAreaElement[]}
   */
  engagementTimeProvidedGuidelinesTextInputs = [...this.engagementTimeAdditionalSection.querySelectorAll('textarea')];

  /**
   * @private
   * @type {FormValidator}
   */
  formValidator

  constructor() {
    super();
    this.formValidator = Stimulus.getControllerForElementAndIdentifier(this.form, 'form-validator').formValidator;
    this.bind();
    this.initializeListeners();
    this.initialize();
  }

  /**
   *
   * @param visible {boolean}
   */
  setProvideGuidelinesVisible(visible) {
    this.engagementTimeAdditionalSection.classList.toggle('hidden', !visible);
    setLocalizedFieldRequired(this.engagementTimeAdditionalSection, visible);
    if (!visible) {
      this.engagementTimeProvidedGuidelinesTextInputs.forEach(input => {
        input.value = '';
      });
    }
    refreshControlValidation(this.formValidator, this.engagementTimeProvidedGuidelinesTextInputs, { ignore: !visible });
  }

  isProvidedGuideGuidelinesSelected() {
    return this.engagementTimeRadioInputs.some(input => input.checked && input.value === EngagementTimeType.ProvideGuidelines);
  }

  /**
   * @private
   */
  bind() {
    this.handleEngagementTimeRadioInputChange = this.handleEngagementTimeRadioInputChange.bind(this);
  }

  /**
   * @private
   */
  initialize() {
    this.setProvideGuidelinesVisible(this.isProvidedGuideGuidelinesSelected())
  }

  /**
   * @private
   */
  initializeListeners() {
    this.rootElement.addEventListener('change', this.handleEngagementTimeRadioInputChange);
  }

  /**
   * @private
   * @param event {Event}
   */
  handleEngagementTimeRadioInputChange(event) {
    const target = event.target;
    if (!(target instanceof HTMLInputElement) || target.type !== 'radio') {
      return;
    }
    this.setProvideGuidelinesVisible(target.value === EngagementTimeType.ProvideGuidelines);
  }
}

export function createEngagementTimeFormHandler() {
  return new EngagementTimeFormHandler();
}
