import { createFormSubmitGuard } from 'src/decidim/volunteering/shared/form_submit_guard';

$(() => {

    const volunteersSection = document.getElementById('volunteers-section');
    const recipientRadioInputs = document.querySelectorAll('#recipients-section input[type=radio]');
    const searchInput = document.getElementById('volunteer-search');
    const volunteerRows = volunteersSection ? volunteersSection.querySelectorAll('table tr') : [];

    // Get expiry date input
    const expiryDateInput = document.querySelector('input[name*="[expiry_date]"]');
    const form = document.querySelector('#document-generation-form, form[data-document-generation-form]');

    createFormSubmitGuard(form, { formActionsRoot: '.form-actions' })

    if (searchInput) {
        searchInput.addEventListener('input', (event) => volunteerSearch(event.target.value));
    }

    // Add expiry date validation
    if (expiryDateInput) {
        expiryDateInput.addEventListener('change', validateExpiryDate);
        expiryDateInput.addEventListener('blur', validateExpiryDate);
    }

    // Add form submission validation
    if (form) {
        form.addEventListener('submit', function (e) {
            if (!validateExpiryDate()) {
                e.preventDefault();
                return false;
            }
        });
    }

    function hideVolunteersSearch() {
        searchInput.value = '';
        volunteerSearch(searchInput.value);
    }

    recipientRadioInputs.forEach(input => {
        input.addEventListener('change', event => {
            toggleSection(event.target);
        })
    });

    function clearSelection(section) {
        section.querySelectorAll('input[type=checkbox]').forEach(checkbox => checkbox.checked = false);
        const selectElement = section.querySelector('select');
        if (selectElement) {
            selectElement._multipleSelect.uncheckAll();
        }
    }

    function toggleSection(recipient) {
        const sections = document.querySelectorAll('[data-section-for]');
        sections.forEach(section => {
            const selected = recipient.id === section.dataset.sectionFor;
            if (!selected) {
                clearSelection(section);
                hideVolunteersSearch();
            }
            section.classList.toggle('hidden', !selected);
        });
    }

    function volunteerSearch(value) {
        const searchTerm = value.toLowerCase();

        volunteerRows.forEach(item => {
            if (!item.dataset.name) {
                return;
            }

            const name = item.dataset.name.toLowerCase();
            if (name.includes(searchTerm)) {
                item.classList.remove('hidden');
            } else {
                item.classList.add('hidden');
            }
        });
    }

    function validateExpiryDate() {
        if (!expiryDateInput || !expiryDateInput.value) {
            // Field is optional, so empty is valid
            clearExpiryDateError();
            return true;
        }

        const selectedDate = new Date(expiryDateInput.value);
        const today = new Date();
        
        // Reset time to 00:00:00 for comparison
        today.setHours(0, 0, 0, 0);
        selectedDate.setHours(0, 0, 0, 0);

        if (selectedDate < today) {
            showExpiryDateError();
            return false;
        } else {
            clearExpiryDateError();
            return true;
        }
    }

    function showExpiryDateError() {
        clearExpiryDateError();
        
        const errorMessage = document.createElement('div');
        errorMessage.className = 'form-error';
        errorMessage.id = 'expiry-date-error';
        errorMessage.textContent = I18n?.t ? 
            I18n.t('decidim.admin.document_generator.document_generation.form.errors.expiry_date_must_be_in_future') :
            'Data wygaśnięcia nie może być z przeszłości'; // Fallback Polish text
        
        const expiryDateContainer = expiryDateInput.closest('.row.column') || expiryDateInput.parentElement;
        expiryDateContainer.appendChild(errorMessage);
        
        // Add error styling
        expiryDateInput.classList.add('is-invalid-input');
    }

    function clearExpiryDateError() {
        const existingError = document.getElementById('expiry-date-error');
        if (existingError) {
            existingError.remove();
        }
        
        expiryDateInput.classList.remove('is-invalid-input');
    }
})
