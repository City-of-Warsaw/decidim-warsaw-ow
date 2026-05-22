document.addEventListener("DOMContentLoaded", function () {
    // Simple implementation since search and pagination are now handled server-side
    const documentTiles = document.querySelectorAll(".document-tile");
    const urlParams = new URLSearchParams(window.location.search);
    const searchQuery = urlParams.get("search");

    // Add search highlighting if search term exists
    if (searchQuery && searchQuery.trim() !== "") {
        highlightSearchTerms(documentTiles, searchQuery);
    }

    function highlightSearchTerms(tiles, searchTerm) {
        const term = searchTerm.toLowerCase();
        
        tiles.forEach(function(tile) {
            const nameElement = tile.querySelector(".document-name");
            if (nameElement) {
                const originalText = nameElement.textContent;
                const lowerText = originalText.toLowerCase();
                
                if (lowerText.includes(term)) {
                    const regex = new RegExp(`(${term})`, 'gi');
                    const highlightedText = originalText.replace(regex, '<mark class="bg-yellow-200">$1</mark>');
                    nameElement.innerHTML = highlightedText;
                }
            }
        });
    }
});