document.addEventListener('DOMContentLoaded', function () {
    const actionButtons = document.querySelectorAll(".event-actions-button")
    const actionContents = document.querySelectorAll(".event-actions-content")

    actionButtons.forEach((button, indexButton) => {
        button.addEventListener("click", function () {
            actionContents.forEach((content, index) => {
                if (indexButton === index) {
                    content.classList.toggle("hidden")
                }
            })
        })
    })

    document.addEventListener('click', function (event) {
        actionContents.forEach((content, index) => {
            if (!actionButtons[index].contains(event.target) && !content.contains(event.target)) {
                content.classList.add('hidden');
            }
        })
    });
})  