$(() => {
    const $modal = $("#institution-data-modal");

    if ($modal.length === 0) {
        return
    }

    $(".action-icon--contact").on("click", (event) => {
        event.preventDefault()

        getInstitutionData(event.currentTarget.href)
    })

    /* eslint-disable */
    async function getInstitutionData(url) {
        let response = await fetch(url);
        if (response.ok) {
            let institutionDataContent = await response.text();
            $("#institution-data-content").html(institutionDataContent);
        } else {
            console.log(`Error-HTTP: " + ${response.status}`);
        }
    }
})
