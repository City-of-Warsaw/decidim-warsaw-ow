const DESKTOP_BREAKPOINT = '1024px';

document.addEventListener("DOMContentLoaded", () => {
    // Initialize aria-expanded based on current state
    const initializeAriaExpanded = (header) => {
        const content = header.nextElementSibling;
        const isExpanded = header.classList.contains("active") || content.style.display === "block" || !content.classList.contains("hidden");
        header.setAttribute("aria-expanded", isExpanded);
    };

    // Initialize all accordion headers
    document.querySelectorAll(".accordion-header").forEach((header) => {
        initializeAriaExpanded(header);
    });

    document.querySelectorAll(".accordion-header").forEach((header) => {
        header.addEventListener("click", () => {
            header.classList.toggle("active");
            const content = header.nextElementSibling;
            
            // Update aria-expanded attribute
            const isExpanded = header.classList.contains("active");
            header.setAttribute("aria-expanded", isExpanded);
            
            // Check if this is an outer accordion (contains child accordions)
            const childAccordions = content.querySelectorAll(".accordion-item .accordion-header");
            
            if (header.classList.contains("active")) {
                content.style.display = "block";
                
                // If this is an outer accordion, open all child accordions
                if (childAccordions.length > 0) {
                    childAccordions.forEach(childHeader => {
                        childHeader.classList.add("active");
                        childHeader.setAttribute("aria-expanded", "true");
                        const childContent = childHeader.nextElementSibling;
                        childContent.style.display = "block";
                    });
                }
            } else {
                content.style.display = "none";
                
                // If this is an outer accordion, close all child accordions
                if (childAccordions.length > 0) {
                    childAccordions.forEach(childHeader => {
                        childHeader.classList.remove("active");
                        childHeader.setAttribute("aria-expanded", "false");
                        const childContent = childHeader.nextElementSibling;
                        childContent.style.display = "none";
                    });
                }
            }
        });
    });
});

const showCategoriesButton = document.querySelectorAll('[id=show-categories-btn]');
const categories = document.getElementById('categories');
const closeCategoriesButton = document.querySelectorAll('[id=close-categories-btn]');

showCategoriesButton.forEach(button => {
    button.addEventListener("click", function () {
        categories.classList.remove('hidden');
        document.body.classList.add('overflow-hidden');
        categories.focus();
    });
})

closeCategoriesButton.forEach(element => {
    element.addEventListener('click', () => {
        hideCategories()
    });
})

window.matchMedia(`(min-width: ${DESKTOP_BREAKPOINT})`).addEventListener('change', () => {
    hideCategories();
});

function hideCategories() {
    categories.classList.add('hidden');
    document.body.classList.remove('overflow-hidden');
}

