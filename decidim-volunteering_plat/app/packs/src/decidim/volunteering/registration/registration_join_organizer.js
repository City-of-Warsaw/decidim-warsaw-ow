$(() => {
    const regonInput = document.getElementById('registration_user_regon');
    const searchButton = document.getElementById('regon-search-button');
    const institutionsSelect = document.getElementById('registration_user_institution_id');
    let fetching = false;

    searchButton.addEventListener('click', () => handleSearchButtonClick());

    async function handleSearchButtonClick() {
        const {value} = regonInput;

        if (fetching || !value) {
            return;
        }

        try {
            fetching = true;
            regonInput.disabled = true;
            searchButton.disabled = true;
            const institutions = await fetchInstitutions(value);
            updateInstitutionsSelectItems(institutions);
            updateInstitutionsSelection(institutions);
        } catch (error) {
            console.log(error);
        }
        regonInput.disabled = false;
        searchButton.disabled = false;
        fetching = false;
    }

    function updateInstitutionsSelection(institutions) {
        if (institutions.length === 1) {
            institutionsSelect.value = institutions[0].id
        } else {
            institutionsSelect.value = ''
        }
    }

    function updateInstitutionsSelectItems(institutions) {
        const optionItem = document.createElement('option');
        while (institutionsSelect.children.length > 1) {
            institutionsSelect.removeChild(institutionsSelect.lastChild)
        }
        institutions.forEach(item => {
            const institutionOption = optionItem.cloneNode(true)
            institutionOption.value = item.id;
            institutionOption.innerText = item.name;
            institutionsSelect.appendChild(institutionOption)
        });
    }

    async function fetchInstitutions(regon) {
        const url = new URL(location.origin.concat('/institutions/search'));
        url.searchParams.set('regon', regon);
        const response = await fetch(url);
        return response.json();
    }
});
