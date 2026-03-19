/**
 * enables live searching functionality (for enhanced user experience)
 * only sends requests every 200ms, so as not to overload the server
 */

document.addEventListener('turbo:load', () => {
  const searchInput = document.getElementById('search-input');
  const searchForm = document.getElementById('search-form');
  const sortInput = document.getElementById('sort-input');
  const sortButtons = document.querySelectorAll('.sort-btn');
  let timer;

  if (searchInput && searchForm) {
    searchInput.addEventListener('input', () => {
      clearTimeout(timer);

      timer = setTimeout(() => {
        searchForm.requestSubmit();
      }, 200);
    });

    if (sortButtons.length > 0) {
      sortButtons.forEach(btn => {
        btn.addEventListener('click', e => {
          e.preventDefault();
          sortInput.value = btn.dataset.sortKey
          searchForm.requestSubmit();
        });
      });
    }
  }
});