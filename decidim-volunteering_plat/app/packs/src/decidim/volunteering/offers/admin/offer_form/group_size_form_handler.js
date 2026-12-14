import {OfferFormHandler} from "./offer_form_handler";
import {refreshControlValidation} from "../offer_form_helpers";

export class GroupSizeFormHandler extends OfferFormHandler {

  maxSizeInput = document.getElementById('offer_group_max_size');

  minSizeInput = document.getElementById('offer_group_min_size');

  rootElement = document.getElementById('group-count');

  constructor() {
    super();
  }

  hasValue() {
    return this.maxSizeInput.value || this.minSizeInput.value;
  }

  /**
   * @param visible {boolean}
   */
  setGroupSizeVisible(visible) {
    this.rootElement.classList.toggle('hidden', !visible);
    this.maxSizeInput.required = visible;
    this.minSizeInput.required = visible;
    this.maxSizeInput.value = '';
    this.minSizeInput.value = '';
    refreshControlValidation(this.getFormValidator(), [this.maxSizeInput, this.minSizeInput], { ignore: !visible });
  }
}

export function createGroupSizeFormHandler() {
  return new GroupSizeFormHandler();
}