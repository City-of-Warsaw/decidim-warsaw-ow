$(() => {
    const toggleFiltersButton = document.getElementById("filters-toggle-button")
    const filtersSection = document.getElementById("filters-section")
    if (toggleFiltersButton) {
        toggleFiltersButton.addEventListener('click', function () {
            filtersSection.classList.toggle('hidden');
        });
    }
})
