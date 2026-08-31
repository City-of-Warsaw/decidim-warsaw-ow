export function createOfferVolunteersSearch(options = {}) {
  const wrapper = document.querySelector('[data-search-url]');
  if (!wrapper) return;

  const searchUrl = wrapper.dataset.searchUrl;
  const input = wrapper.querySelector('.js-volunteer-search-input');
  const resultsContainer = document.getElementById('volunteer-search-results');
  const spinner = wrapper.querySelector('.js-volunteer-search-spinner');

  if (!input || !resultsContainer) return;

  function showSpinner() { spinner && spinner.classList.remove('hidden'); }
  function hideSpinner() { spinner && spinner.classList.add('hidden'); }

  let debounceTimer;

  input.addEventListener('keydown', (event) => {
    if (event.key === 'Enter') {
      event.preventDefault();
    }
  });

  input.addEventListener('input', () => {
    clearTimeout(debounceTimer);
    debounceTimer = setTimeout(() => {
      const query = input.value.trim();

      const url = new URL(searchUrl, window.location.origin);
      if (query) {
        url.searchParams.set('q', query);
      }
      // Legacy params for the default (non-context) results partial
      if (options.includeTags) {
        url.searchParams.set('include_tags', options.includeTags);
      }
      if (options.includePositions) {
        url.searchParams.set('include_positions', options.includePositions);
      }
      if (options.includeTaskTeams) {
        url.searchParams.set('include_task_teams', options.includeTaskTeams);
      }

      showSpinner();
      fetch(url.toString())
        .then(response => response.text())
        .then(html => {
          document.dispatchEvent(new CustomEvent('volunteers:search:results', { detail: { resultsContainer } }));
          resultsContainer.innerHTML = html;
          updateApplications();
          resultsContainer.classList.toggle('hidden', !query);
          document.dispatchEvent(new CustomEvent('ajax:loaded', { detail: resultsContainer }));
        })
        .catch(error => console.error('Volunteer search error:', error))
        .finally(hideSpinner);
    }, 300);
  });

  resultsContainer.addEventListener('click', (e) => {
    const loadMoreBtn = e.target.closest('.js-load-more-volunteers');
    if (!loadMoreBtn) return;

    e.preventDefault();
    loadNextPage(loadMoreBtn);
  });

  function updateApplications() {
    resultsContainer.querySelectorAll('[data-application-id]').forEach(application => {
      const listContainsUser = getHiddenInputs().some(input => input.value === application.dataset.applicationId);
      if (listContainsUser) {
        const addButton = application.querySelector('.js-add-volunteer');
        if (addButton) {
          replaceAddUserButton(addButton);
        }
      }
    })
  }

  function loadNextPage(btn) {
    const nextPage = btn.dataset.nextPage;
    const loadingLabel = btn.dataset.loadingLabel || '…';
    const query = input.value.trim();

    const url = new URL(searchUrl, window.location.origin);
    if (query) url.searchParams.set('q', query);
    url.searchParams.set('page', nextPage);

    btn.disabled = true;
    btn.textContent = loadingLabel;

    fetch(url.toString())
      .then(r => r.text())
      .then(html => {
        const parser = new DOMParser();
        const doc = parser.parseFromString(html, 'text/html');

        // Append new <li> items to the existing list
        const existingList = resultsContainer.querySelector('.volunteer-search-results-list');
        const newList = doc.querySelector('.volunteer-search-results-list');
        if (existingList && newList) {
          newList.querySelectorAll('.volunteer-search-result-item').forEach(li => existingList.appendChild(li));
        }

        // Update visible count label
        const countEl = resultsContainer.querySelector('.js-results-count');
        if (countEl) {
          const template = countEl.dataset.countTemplate || '{visible} z {total}';
          const totalCount = countEl.dataset.totalCount;
          const visibleCount = existingList
            ? existingList.querySelectorAll('[data-application-id]').length
            : 0;
          countEl.textContent = template
            .replace('{visible}', visibleCount)
            .replace('{total}', totalCount);
        }

        // Replace or remove the "load more" button
        const newLoadMoreBtn = doc.querySelector('.js-load-more-volunteers');
        if (newLoadMoreBtn) {
          btn.replaceWith(newLoadMoreBtn);
        } else {
          btn.remove();
        }

        document.dispatchEvent(new CustomEvent('ajax:loaded', { detail: resultsContainer }));
      })
      .catch(err => {
        console.error('Load more error:', err);
        btn.disabled = false;
      });
  }

  document.addEventListener('click', (event) => {
    if (!event.target.isConnected) return;
    if (!wrapper.contains(event.target) && !resultsContainer.contains(event.target)) {
      resultsContainer.classList.add('hidden');
    }
  });
}

function replaceAddUserButton(button) {
  const addedLabel = button.dataset.addedLabel || button.textContent.trim();
  const span = document.createElement('span');
  span.className = 'text-sm text-neutral-400 text-right';
  span.textContent = addedLabel;
  button.replaceWith(span);
}

function getHiddenInputs() {
  return [...document.querySelectorAll('#volunteers-all-selections input')];
}

function buildCheckboxId(hiddenInputId, applicationId) {
  return `${hiddenInputId}${applicationId}`;
}

function addHiddenCheckbox(applicationId, hiddenInputName, hiddenInputId, hiddenInputsContainer) {
  if (!hiddenInputsContainer) return;
  const hiddenCheckboxId = buildCheckboxId(hiddenInputId, applicationId);
  let hiddenCheckbox = hiddenInputsContainer.querySelector(`#${hiddenCheckboxId}`);
  if (hiddenCheckbox) {
    return;
  }
  hiddenCheckbox = document.createElement('input');
  hiddenCheckbox.type = 'checkbox';
  hiddenCheckbox.id = hiddenCheckboxId;
  hiddenCheckbox.name = hiddenInputName.replace('[]', `[${applicationId}]`);
  hiddenCheckbox.value = applicationId;
  hiddenCheckbox.checked = true;
  hiddenInputsContainer.appendChild(hiddenCheckbox);
}

export function initVolunteerAddButton({ resultsContainer, assignedVolunteersContainerSelector, assignedIds, onAdd, hiddenInputName, hiddenInputId, hiddenInputsContainerSelector }) {
  if (!resultsContainer) return;

  let assignmentsTable;
  const addedTableRows = [];
  const assignedVolunteersContainer = document.querySelector(assignedVolunteersContainerSelector);
  const hiddenInputsContainer = document.querySelector(hiddenInputsContainerSelector);

  if (assignedVolunteersContainer) {
    assignedVolunteersContainer.addEventListener('click', handleUserSelectionChange);
  }

  document.addEventListener('volunteers:pageChange', handlePageChange);

  resultsContainer.addEventListener('click', (e) => {
    const btn = e.target.closest('.js-add-volunteer');
    if (!btn) return;

    const item = btn.closest('[data-application-id]');
    if (!item) return;

    const appId = parseInt(item.dataset.applicationId);
    if (assignedIds.includes(appId)) return;

    assignedIds.push(appId);
    replaceAddUserButton(btn)
    const row = item.querySelector('table tr');

    addHiddenCheckbox(appId, hiddenInputName, hiddenInputId, hiddenInputsContainer);
    const tableBody = getAssignmentsTable();
    if (!tableBody) return;

    const checkbox = row.querySelector('input[type="checkbox"]');
    checkbox.checked = true;

    addedTableRows.push(row);
    tableBody.insertBefore(row, tableBody.firstChild);

    if (onAdd instanceof Function) {
      onAdd(row);
    }
  });

  function getAssignmentsTable() {
    if (assignmentsTable && assignmentsTable.isConnected) {
      return assignmentsTable
    }
    assignmentsTable = assignedVolunteersContainer.querySelector('.table-ow tbody');
    return assignmentsTable;
  }

  function handlePageChange(event) {
    const table = getAssignmentsTable();

    if (event.detail.page === 1) {
      addedTableRows.forEach(row => {
        table.insertBefore(row, table.firstChild);
      });
    }
    assignedVolunteersContainer.querySelectorAll('tbody input[type="checkbox"]').forEach(checkbox => {
      const hiddenCheckbox = document.getElementById(buildCheckboxId(hiddenInputId, parseInt(checkbox.value)));
      if (hiddenCheckbox) {
        checkbox.checked = hiddenCheckbox.checked;
      }
    });
  }

  function handleUserSelectionChange(event) {
    if (!event.target.closest('input[type="checkbox"]')) return;

    const hiddenCheckbox = document.getElementById(buildCheckboxId(hiddenInputId, parseInt(event.target.value)));
    if (hiddenCheckbox) {
      hiddenCheckbox.checked = event.target.checked;
    }
  }
}
