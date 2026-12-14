import { Controller } from "@hotwired/stimulus"
import formTimepicker from "src/decidim/datepicker/form_timepicker"

export default class extends Controller {
  connect() {
    this.timepicker = formTimepicker(this.element)
  }

  disconnect() {
    this.timepicker = null;
  }
}
