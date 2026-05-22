document.addEventListener("DOMContentLoaded", function() {
  // Enhanced search form functionality
  const searchForm = document.querySelector('.search-form');
  const searchInput = document.querySelector('.search-input');
  const clearButton = document.querySelector('.button.hollow');
  
  // Auto-focus search input on page load
  if (searchInput) {
    searchInput.focus();
  }
  
  // Clear search functionality
  if (clearButton && searchInput) {
    clearButton.addEventListener('click', function(e) {
      searchInput.value = '';
      searchInput.focus();
    });
  }
  
  // Export modal functionality
  const exportButton = document.querySelector('[data-open="export-modal"]');
  const exportModal = document.getElementById('export-modal');
  const closeModalButtons = document.querySelectorAll('[data-close]');
  
  if (exportButton && exportModal) {
    exportButton.addEventListener('click', function(e) {
      e.preventDefault();
      exportModal.style.display = 'block';
      exportModal.setAttribute('aria-hidden', 'false');
    });
  }
  
  closeModalButtons.forEach(function(button) {
    button.addEventListener('click', function() {
      if (exportModal) {
        exportModal.style.display = 'none';
        exportModal.setAttribute('aria-hidden', 'true');
      }
    });
  });
  
  // Close modal on background click
  if (exportModal) {
    exportModal.addEventListener('click', function(e) {
      if (e.target === exportModal) {
        exportModal.style.display = 'none';
        exportModal.setAttribute('aria-hidden', 'true');
      }
    });
  }
  
  // Close modal on Escape key
  document.addEventListener('keydown', function(e) {
    if (e.key === 'Escape' && exportModal && exportModal.style.display === 'block') {
      exportModal.style.display = 'none';
      exportModal.setAttribute('aria-hidden', 'true');
    }
  });
  
  // Table row hover effects
  const tableRows = document.querySelectorAll('.table-list tbody tr');
  tableRows.forEach(function(row) {
    row.addEventListener('mouseenter', function() {
      this.classList.add('is-hovered');
    });
    
    row.addEventListener('mouseleave', function() {
      this.classList.remove('is-hovered');
    });
  });
  
  // Responsive table scrolling indicator
  const tableContainer = document.querySelector('.table-scroll');
  if (tableContainer) {
    function checkScroll() {
      const isScrollable = tableContainer.scrollWidth > tableContainer.clientWidth;
      tableContainer.classList.toggle('is-scrollable', isScrollable);
    }
    
    checkScroll();
    window.addEventListener('resize', checkScroll);
  }
});
