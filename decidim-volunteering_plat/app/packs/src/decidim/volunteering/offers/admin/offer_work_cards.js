import {createBulkSelectionToggler} from "src/decidim/bulk_selection_toggler";
import {withAdminLocale} from "src/decidim/locale_path";
import { initLinkClickGuard } from "src/decidim/volunteering/shared/link_click_guard";

initLinkClickGuard();

$(() => {
    const workCardsListSelector = '.table-ow'
    const workCardsListElement = document.querySelector(workCardsListSelector);

    const generateReportButton = document.getElementById("generate-report-button");
    const checkboxes = document.querySelectorAll(".js-check-all-work-cards");

    if (generateReportButton){
        generateReportButton.addEventListener("click", (e) => {
            const selectedIds = Array.from(checkboxes)
                .filter(cb => cb.checked)
                .map(cb => cb.value)
                .join(',');
            
            const segments = window.location.pathname.split("/");
            const offersIndex = segments.indexOf("offers");
            const offerId = offersIndex >= 0 ? segments[offersIndex + 1] : null;
            const actionUrl = withAdminLocale(`/admin/volunteering/offers/${offerId}/work_cards_reports/prepare`);

            const form = document.createElement('form');
            form.method = 'POST';
            form.action = actionUrl;
            
            const csrfToken = document.querySelector('meta[name="csrf-token"]').content;
            const csrfInput = document.createElement('input');
            csrfInput.type = 'hidden';
            csrfInput.name = 'authenticity_token';
            csrfInput.value = csrfToken;
            form.appendChild(csrfInput);

            const idsInput = document.createElement('input');
            idsInput.type = 'hidden';
            idsInput.name = 'ids';
            idsInput.value = selectedIds;
            form.appendChild(idsInput);

            document.body.appendChild(form);
            form.submit();
        });
    }

    createBulkSelectionToggler({
        checkboxSelector: '.js-check-all-work-cards',
        checkboxAllSelector: '#js-check-all',
        wrapperElementSelector: workCardsListSelector,
        onCheckboxSelect: (event) => {
            const workCardId = $(event.target).val();
            synchronizeHiddenInput(workCardId, true);
            generateReportButton.classList.remove('!hidden');
        },
        onCheckboxDeselect: (event) => {
            const workCardId = $(event.target).val();
            synchronizeHiddenInput(workCardId, false);
        },
        onAllCheckboxesSelected: () => {
            if (workCardsCount()) {
                generateReportButton.classList.remove('!hidden');
            }
        },
        onAllCheckboxesDeselected: () => {
            generateReportButton.classList.add('!hidden');
        }
    })

    const workCardsCount = () => {
        return workCardsListElement.querySelectorAll('tbody tr').length
    }
    
    const synchronizeHiddenInput = (workCardId, checked) => {
        $(`.js-work-card-id-${workCardId}`).prop("checked", checked);
    }
});

