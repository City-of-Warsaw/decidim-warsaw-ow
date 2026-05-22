import {OfferFormHandler} from "./offer_form_handler";
import {setLocalizedFieldRequired} from "../offer_form_helpers";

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

  constructor() {
    super();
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
    this.engagementTimeProvidedGuidelinesTextInputs.forEach(input => {
      if (!visible) {
        input.value = '';
        $(this.form).foundation('validateInput', $(input));
      }
    });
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