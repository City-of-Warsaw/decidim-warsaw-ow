import {getDictionary} from "src/decidim/refactor/moved/i18n";

// GUS Data Fetching Functionality for Migration
document.addEventListener("DOMContentLoaded", function () {
  console.log("Migration organizer script loaded");
  const gusI18n = getDictionary("gus");
  
  // Handle organization type selection
  setupOrganizationTypeSelection();
  
  // Setup GUS data fetching
  setupGusDataFetching();
  
  function setupOrganizationTypeSelection() {
    const mainRadio = document.getElementById('organization_type_main');
    const branchRadio = document.getElementById('organization_type_branch');
    const mainSection = document.getElementById('organization-type-main');
    const branchSection = document.getElementById('organization-type-branch');
    
    console.log("Setting up organization type selection");
    console.log("Main radio:", mainRadio);
    console.log("Branch radio:", branchRadio);
    console.log("Main section:", mainSection);
    console.log("Branch section:", branchSection);
    
    function toggleSections() {
      if (mainRadio && branchRadio && mainSection && branchSection) {
        if (mainRadio.checked) {
          mainSection.style.display = 'block';
          branchSection.style.display = 'none';
          console.log("Showing main section, hiding branch section");
        } else if (branchRadio.checked) {
          mainSection.style.display = 'none';
          branchSection.style.display = 'block';
          console.log("Showing branch section, hiding main section");
        } else {
          // Default to main office
          mainSection.style.display = 'block';
          branchSection.style.display = 'none';
          if (mainRadio) {
            mainRadio.checked = true;
          }
          console.log("Default: showing main section, hiding branch section");
        }
      }
    }
    
    if (mainRadio && branchRadio) {
      mainRadio.addEventListener('change', toggleSections);
      branchRadio.addEventListener('change', toggleSections);
      
      // Set initial state
      toggleSections();
    }
  }
  
  function setupGusDataFetching() {
    const gusButtons = document.querySelectorAll(".get-gus-data-button");
    console.log("Found GUS buttons:", gusButtons.length);
    
    gusButtons.forEach(function(gusButton) {
      console.log("Setting up button:", gusButton);
      const formContainer = gusButton.closest('.organization-type');
      const regonField = formContainer ? formContainer.querySelector('input[name*="[regon]"]') : null;
      
      console.log("Form container:", formContainer);
      console.log("Regon field:", regonField);
      console.log("Regon field name:", regonField ? regonField.name : "NO REGON FIELD");
      
      // Sprawdź wszystkie pola w kontenerze
      if (formContainer) {
        const allInputs = formContainer.querySelectorAll('input');
        console.log("All inputs in container:", allInputs.length);
        allInputs.forEach((input, index) => {
          console.log(`Input ${index}: name="${input.name}", type="${input.type}", value="${input.value}"`);
        });
      }
      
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
  }
  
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
      body: JSON.stringify({ regon: regon })
    })
    .then(response => {
      console.log("Response status:", response.status);
      console.log("Response headers:", response.headers);
      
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
        showSuccess(gusI18n.dataLoaded, gusButton);
      } else {
        showError(data.error || gusI18n.apiError, gusButton);
      }
    })
    .catch(error => {
      console.error('Error:', error);
      showError(error.message || gusI18n.apiError, gusButton);
    })
    .finally(() => {
      // Re-enable button and restore original text
      gusButton.disabled = false;
      gusButton.innerHTML = originalText;
    });
  }
  
  function populateForm(data, formContainer) {
    console.log("Populating form with data:", data);
    console.log("Form container:", formContainer);
    
    // Create field mapping for migration form - using standard field names like in registration
    const fieldMapping = {
      'name': data.name || data.nazwa,
      'nip': data.nip,
      'krs': data.krs,
      'regon': data.regon, // This now contains the original REGON from the service
      'legal_form': data.legal_form || data.forma_prawna,
      'street_name': data.street_name || data.ulica,
      'building_no': data.building_no || data.numer_budynku,
      'apartment_no': data.apartment_no || data.numer_lokalu,
      'postal_code': data.postal_code || data.kod_pocztowy,
      'city': data.city || data.miasto,
      'email': data.email,
      'phone_number': data.phone_number,
      'website': data.website // This now contains properly formatted URL from the service
    };
    
    // Fill form fields within the specific form container
    Object.entries(fieldMapping).forEach(([fieldName, value]) => {
      if (value) {
        console.log(`=== SETTING FIELD ${fieldName} ===`);
        console.log(`Field name: ${fieldName}`);
        console.log(`Value: ${value}`);
        
        // Szukaj wszystkich możliwych selektorów
        const selectors = [
          `input[name="user[institution][${fieldName}]"]`,
          `input[name="user[institution][${fieldName}_readonly]"]`,
          `textarea[name="user[institution][${fieldName}]"]`,
          `textarea[name="user[institution][${fieldName}_readonly]"]`
        ];
        
        console.log(`Selectors to try:`, selectors);
        
        selectors.forEach(selector => {
          const fields = formContainer.querySelectorAll(selector);
          console.log(`Selector "${selector}" found ${fields.length} fields`);
          
          fields.forEach((field, index) => {
            console.log(`  Field ${index}:`, field);
            console.log(`  Field name: ${field.name}`);
            console.log(`  Field type: ${field.type}`);
            console.log(`  Field value before: ${field.value}`);
            console.log(`  Field disabled: ${field.disabled}`);
            console.log(`  Field readonly: ${field.readOnly}`);
            
            field.value = value;
            console.log(`  Field value after: ${field.value}`);
          });
        });
        
        // Dodatkowy debug - sprawdź wszystkie pola w kontenerze
        const allFields = formContainer.querySelectorAll('input, textarea');
        console.log(`\nAll fields in container (${allFields.length} total):`);
        allFields.forEach((field, index) => {
          if (field.name.includes(fieldName)) {
            console.log(`  Matching field ${index}: name="${field.name}", value="${field.value}", type="${field.type}"`);
          }
        });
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
    // Remove any existing notifications
    const existingNotifications = gusButton.parentElement.querySelectorAll('.gus-notification');
    existingNotifications.forEach(notification => notification.remove());
    
    // Create and show notification
    const notification = document.createElement('div');
    notification.className = `gus-notification mt-2 p-2 rounded ${type === 'error' ? 'bg-red-100 text-red-700' : 'bg-green-100 text-green-700'}`;
    notification.textContent = message;
    
    gusButton.parentElement.appendChild(notification);
    
    // Auto-remove only success messages after 5 seconds, keep error messages visible
    if (type === 'success') {
      setTimeout(() => {
        if (notification.parentElement) {
          notification.remove();
        }
      }, 5000);
    }
  }
  
  // Setup social media functionality
  setupSocialMedia();
  
  function setupSocialMedia() {
    // Setup for main organization section
    setupSocialMediaSection('main');
    
    // Setup for branch organization section
    setupSocialMediaSection('branch');
  }
  
  function setupSocialMediaSection(type) {
    const addButton = document.getElementById(`add-social-media-${type}`);
    const socialMediaContainer = document.getElementById(`social-media-fields-${type}`);
    
    if (!addButton || !socialMediaContainer) {
      console.log(`Social media elements not found for ${type}`);
      return;
    }
    
    function updateRemoveButtons() {
      const socialMediaFields = socialMediaContainer.querySelectorAll('.social-media-field');
      socialMediaFields.forEach((field, index) => {
        const removeButton = field.querySelector('.remove-social-media');
        if (removeButton) {
          if (socialMediaFields.length > 1) {
            removeButton.style.display = "flex";
          } else {
            removeButton.style.display = "none";
          }
        }
      });
    }

    addButton.addEventListener("click", function () {
      const newField = document.createElement("li");
      newField.className = "social-media-field";
      newField.innerHTML = `
              <div class="section__col-2 pl-4">
                <div>
                  <label class="block text-sm font-medium mb-2">${getTranslation('social_media_label')}</label>
                  <input type="text" name="user[social_media_labels][]" placeholder="${getTranslation('social_media_label_placeholder')}" class="form-control">
                </div>
                <div>
                  <label class="block text-sm font-medium mb-2">${getTranslation('social_media_url')}</label>
                  <input type="text" name="user[social_media_urls][]" placeholder="${getTranslation('social_media_url_placeholder')}" class="form-control">
                </div>
                <div class="relative md:top-[40px] basis-0"><button type="button" class="text-error-800 remove-social-media items-center gap-1" style="display: none;"><svg class="w-4 h-4" fill="currentColor" viewBox="0 0 16 16"><path d="M6.5 1h3a.5.5 0 0 1 .5.5v1H6v-1a.5.5 0 0 1 .5-.5ZM11 2.5v-1A1.5 1.5 0 0 0 9.5 0h-3A1.5 1.5 0 0 0 5 1.5v1H2.506a.58.58 0 0 0-.01 1.152l.557 10.5c.08 1.498 1.301 2.688 2.8 2.688h4.294c1.5 0 2.72-1.19 2.8-2.688l.557-10.5A.58.58 0 0 0 13.494 2.5H11Z"/></svg><span class="inline-block md:hidden">${getTranslation('remove_social_media')}</span></button></div>
              </div>
              `;

      socialMediaContainer.appendChild(newField);
      updateRemoveButtons();

      newField
        .querySelector(".remove-social-media")
        .addEventListener("click", function () {
          newField.remove();
          updateRemoveButtons();
        });
    });

    // Setup initial remove buttons
    socialMediaContainer.querySelectorAll('.remove-social-media').forEach(button => {
      button.addEventListener('click', function() {
        button.closest('.social-media-field').remove();
        updateRemoveButtons();
      });
    });

    updateRemoveButtons();
  }
  
  function getTranslation(key) {
    const translations = {
      'social_media_label': document.documentElement.lang === 'pl' ? 'Nazwa platformy' : 'Platform name',
      'social_media_url': document.documentElement.lang === 'pl' ? 'Link do profilu' : 'Profile link',
      'social_media_label_placeholder': document.documentElement.lang === 'pl' ? 'Wprowadź nazwę platformy' : 'Enter platform name',
      'social_media_url_placeholder': document.documentElement.lang === 'pl' ? 'Wprowadź adres URL do profilu' : 'Enter profile URL',
      'remove_social_media': document.documentElement.lang === 'pl' ? 'Usuń' : 'Remove'
    };
    return translations[key] || key;
  }
});
