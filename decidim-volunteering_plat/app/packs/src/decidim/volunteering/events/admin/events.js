$(() => {
    const filterByDatesBtn = document.getElementById('filter-by-dates-btn');
    const publishDateFromDateInput = document.getElementById('published_at_gteq_date');
    const publishDateFromTimeInput = document.getElementById('published_at_gteq_time');
    const publishDateToDateInput = document.getElementById('published_at_lteq_date');
    const publishDateToTimeInput = document.getElementById('published_at_lteq_time');

    filterByDatesBtn.addEventListener('click', e => {
        const currentUrl = new URL(location.href);
        if (publishDateFromDateInput && publishDateFromDateInput.value) {
            let dateFrom = publishDateFromDateInput.value;
            if (publishDateFromTimeInput && publishDateFromTimeInput.value) {
                dateFrom += ` ${publishDateFromTimeInput.value}`
            }
            currentUrl.searchParams.append('q[published_at_gteq]', dateFrom);
        }
        if (publishDateToDateInput.value) {
            let dateTo = publishDateToDateInput.value;
            if (publishDateToTimeInput && publishDateToTimeInput.value) {
                dateTo += ` ${publishDateFromTimeInput.value}`
            }
            currentUrl.searchParams.append('q[published_at_lteq]', dateTo);
        }
        location.href = currentUrl.toString();
    })
})
