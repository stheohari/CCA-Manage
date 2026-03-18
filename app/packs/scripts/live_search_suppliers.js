/**
 * enables live searching functionality (for enhanced user experience)
 * only sends requests every 200ms, so as not to overload the server
 */

document.addEventListener('turbo:load', () => {
  const searchInput = document.getElementById('supplier-search-input');
  const searchForm = document.getElementById('supplier-search-form');
  let timer;

  if (searchInput && searchForm) {
    searchInput.addEventListener('input', () => {
      clearTimeout(timer);

      timer = setTimeout(() => {
        searchForm.requestSubmit();
      }, 200);
    });
  }
});