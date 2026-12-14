import {createFormChangeHandler} from "./form_change_handler";

/**
 * Handles saving form as draft
 * @param form {HTMLFormElement}
 */
export function saveDraftHandler(form) {
  const saveDraftButton = document.getElementById('save-draft-button');
  const formValidator = Stimulus.getControllerForElementAndIdentifier(form, 'form-validator').formValidator;

  if (!saveDraftButton) {
    return;
  }
  const { actionUrl } = saveDraftButton.dataset;
  
  // If no action URL is provided, hide the button and don't attach handlers
  if (!actionUrl) {
    saveDraftButton.style.display = 'none';
    return;
  }
  
  createFormChangeHandler(form, {
    selectFields: key => key.match(/^offer|questionnaire/),
    onChange: (changed) => {
      if (!form.classList.contains('clone_offer')) {
        saveDraftButton.disabled = !changed;
      }
      const tooltipElement = saveDraftButton.parentElement;
      if (tooltipElement) {
        saveDraftButton.parentElement.setAttribute('data-tooltip-disabled', changed.toString());
      }
    }
  });

  function handleSaveDraftButtonClick(event) {
    event.preventDefault();
    
    // Set new action URL for save_draft route
    form.action = actionUrl;
    
    // Determine if this is a collection route (save_draft) or member route (update_draft)
    // Collection route: POST /offers/save_draft (for new offers and cloning)
    // Member route: PATCH /offers/:id/update_draft (for editing existing drafts)
    const isCollectionRoute = actionUrl.includes('/save_draft');
    
    if (isCollectionRoute) {
      // For collection route (save_draft), use POST method
      // Remove any existing _method hidden field to prevent PATCH/PUT
      const methodInput = form.querySelector('input[name="_method"]');
      if (methodInput) {
        methodInput.remove();
      }
      
      // Explicitly set form method to POST
      form.method = 'post';
      form.setAttribute('method', 'post');
    }
    // For member route (update_draft), keep existing method (PATCH via _method hidden field)
    
    // $(form).foundation('disableValidation');
    formValidator.disableValidation();
    $(form).submit();
  }

  saveDraftButton.addEventListener('click', handleSaveDraftButtonClick);
}
