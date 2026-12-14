import FormFilterController from "src/decidim/controllers/form_filter/controller"
import { registerCallback } from "src/decidim/refactor/moved/history"

// Decidim 0.31 ported form-filter from jQuery and still checks `.length`
// on the element returned by querySelector. That value is undefined, so the
// spinner class is never applied. Replace only the mount method; filtering,
// history and counters stay in the gem controller.
FormFilterController.prototype.mountComponent = function mountComponent() {
  if (this.element.length > 0 && !this.mounted) {
    this.mounted = true;
    let queue = 0;

    let contentContainer = document.querySelector("main");
    if (!contentContainer && this.element.dataset.remoteFill) {
      contentContainer = document.querySelector(this.element.dataset.remoteFill);
    }

    this.element.querySelectorAll("input:not([data-disable-dynamic-change]), select:not([data-disable-dynamic-change])").forEach((element) => {
      element.addEventListener("change", this._onFormChange);
    })

    this.currentFormRequest = null;

    this.element.addEventListener("ajax:beforeSend", (event) => {
      if (this.currentFormRequest) {
        this.currentFormRequest.abort();
      }
      this.currentFormRequest = event.detail[0];
      queue += 1;
      if (queue > 0 && contentContainer && !contentContainer.classList.contains("spinner-container")) {
        contentContainer.classList.add("spinner-container");
      }
    });

    document.addEventListener("ajax:success", () => {
      queue -= 1;
      if (queue <= 0 && contentContainer) {
        contentContainer.classList.remove("spinner-container");
      }
    });

    document.addEventListener("ajax:error", () => {
      queue -= 1;
      if (queue <= 0 && contentContainer) {
        contentContainer.classList.remove("spinner-container");
      }
    });

    this.theCheckBoxesTree.setContainerForm(this.element);

    registerCallback(`filters-${this.id}`, (currentState) => {
      this._onPopState(currentState);
    });
  }
}
