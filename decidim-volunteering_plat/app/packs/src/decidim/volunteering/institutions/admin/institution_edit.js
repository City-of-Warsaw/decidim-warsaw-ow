import {getDictionary} from "src/decidim/refactor/moved/i18n";

// GUS Data Fetching Functionality
document.addEventListener("DOMContentLoaded", function () {
    const gusButtons = document.querySelectorAll(".get-gus-data-button");
    const gusMessages = Decidim.config.config.messages.gus;
    const gusI18n = getDictionary("gus");

    gusButtons.forEach(function (gusButton) {
        const formContainer = document.querySelector('.ow-form');
        const regonField = formContainer.querySelector('input[name="institution[regon]"]');

        if (gusButton && regonField) {
            gusButton.addEventListener("click", function (e) {
                e.preventDefault();

                const regon = regonField.value.trim();
                if (!regon) {
                    showError(gusI18n.regonRequired, gusButton);
                    return;
                }

                fetchGusData(regon, gusButton, formContainer);
            });
        }
    });

    function fetchGusData(regon, gusButton, formContainer) {
        // Disable button and show loading state
        gusButton.disabled = true;
        const originalText = gusButton.innerHTML;
        gusButton.innerHTML = gusI18n.loading;

        // Get CSRF token
        const csrfToken = document.querySelector('meta[name="csrf-token"]').getAttribute('content');

        fetch('/registration/gus_data/fetch', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'X-CSRF-Token': csrfToken
            },
            body: JSON.stringify({regon: regon})
        })
            .then(response => {
                // Handle rate limiting
                if (response.status === 429) {
                    return response.json().then(data => {
                        // Use translated message from button's data attribute
                        const rateLimitMsg = gusButton.dataset.rateLimitMsg || data.error;
                        throw new Error(rateLimitMsg);
                    });
                }
                return response.json();
            })
            .then(data => {
                if (data.success) {
                    populateForm(data.data, formContainer);
                    showSuccess(gusMessages.dataLoaded, gusButton);
                } else {
                    showError(data.error || gusI18n.apiError, gusButton);
                }
            })
            .catch(error => {
                console.error('Error:', error);
                showError(error.message || gusI18n.apiError, gusButton);
            })
            .finally(() => {
                // Re-enable button
                gusButton.disabled = false;
                gusButton.innerHTML = originalText;
            });
    }

    function populateForm(data, formContainer) {
        // Map GUS data to form fields
        const fieldMapping = {
            'name': data.name,
            'nip': data.nip,
            'krs': data.krs,
            'legal_form': data.legal_form,
            'street_name': data.street_name,
            'building_no': data.building_no,
            'apartment_no': data.apartment_no,
            'postal_code': data.postal_code,
            'city': data.city
        };

        // Fill form fields within the specific form container
        Object.entries(fieldMapping).forEach(([fieldName, value]) => {
            if (value) {
                const fields = formContainer.querySelectorAll(`
          input[name="institution[${fieldName}]"],
          input[name="institution[${fieldName}_readonly]"],
          textarea[name="institution[${fieldName}]"],
          textarea[name="institution[${fieldName}_readonly]"]`);
                fields.forEach(field => field.value = value)
            }
        });
    }

    function showError(message, gusButton) {
        showNotification(message, 'error', gusButton);
    }

    function showSuccess(message, gusButton) {
        showNotification(message, 'success', gusButton);
    }

    function showNotification(message, type, gusButton) {
        // Remove existing notifications in this form container
        const formContainer = document.querySelector('.ow-form');
        const existingNotifications = formContainer.querySelectorAll('.gus-notification');
        existingNotifications.forEach(notification => notification.remove());

        // Create notification element
        const notification = document.createElement('div');
        notification.className = `gus-notification alert alert-${type === 'error' ? 'danger' : 'success'} mt-2`;
        notification.style.cssText = `
      padding: 12px 16px;
      margin-top: 8px;
      border-radius: 4px;
      font-size: 14px;
      ${type === 'error' ?
            'background-color: #fee; border: 1px solid #fcc; color: #c33;' :
            'background-color: #efe; border: 1px solid #cfc; color: #363;'}
    `;
        notification.textContent = message;

        // Insert notification after the GUS button
        // gusButton.parentNode.insertBefore(notification, gusButton.nextSibling);
        gusButton.parentNode.after(notification);

        // Auto-remove only success messages after 5 seconds, keep error messages visible
        if (type === 'success') {
            setTimeout(() => {
                if (notification.parentNode) {
                    notification.remove();
                }
            }, 5000);
        }
    }

    const gusFields = ['name', 'nip', 'krs', 'legal_form', 'street_name', 'building_no', 'apartment_no', 'postal_code', 'city'];
    for (const field of gusFields) {
        const targetElement = document.querySelector(`[name="institution[${field}_readonly]`);
        const sourceElement = document.querySelector(`[name="institution[${field}]`);
        if (targetElement && sourceElement) {
            targetElement.value = sourceElement.value;
        }
    }
});
