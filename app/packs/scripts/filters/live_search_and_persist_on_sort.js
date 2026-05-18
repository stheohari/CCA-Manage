/**
 * enables live searching functionality (for enhanced user experience)
 *    only sends requests every 100ms, so as not to overload the server
 * also makes filters and searches persist when being sorting. without this,
 *    sorting after filtering/searching will remove the search/filters
 */

document.addEventListener('turbo:load', () => {
  // for the live search
  const searchForms = document.querySelectorAll('.filter-form');

  searchForms.forEach((searchForm) => {
    const searchInput = searchForm.querySelector('.filter-bar-search');

    // for the sort toggle + dropdown
    const sortToggle = document.getElementById('sort-dropdown-toggle');
    const sortInput = document.getElementById('sort-input');
    const sortButtons = document.querySelectorAll('.sort-btn');

    sortButtons.forEach(b => {
      b.setAttribute('aria-pressed', b.classList.contains('active') ? 'true' : 'false');
    });

    if (searchInput) {
      let timer;

      // handles the live search with rate limiting (100ms)
      searchInput.addEventListener('input', () => {
        clearTimeout(timer);
        timer = setTimeout(() => {
          searchForm.requestSubmit();
        }, 100);
      });
    }

    // stops sorting from deleting all other active filters
    if (sortButtons.length > 0) {
      sortButtons.forEach(btn => {
        btn.addEventListener('click', e => {
          e.preventDefault();

          // update hidden sort input
          if (sortInput) {
            sortInput.value = btn.dataset.sortKey
          }

          // visual updates (refresh handled by filter_partial_helper)
          if (sortToggle) {
            sortToggle.textContent = `Sort: ${btn.dataset.label}`;
          }
          
          sortButtons.forEach(b => {
            b.classList.remove('active');
            b.setAttribute('aria-pressed', 'false');
          });
          btn.classList.add('active');
          btn.setAttribute('aria-pressed', 'true');

          searchForm.requestSubmit();
        });
      });
    }
  });
});