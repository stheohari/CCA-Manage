/**
 * handles the search logic for any filters that allow for searching.
 * iterates through all possible dropdown searches (for code reusability :D)
 */

document.addEventListener('turbo:load', () => {
  const dropdownSearches = document.querySelectorAll('.dropdown-search-input');
  
  dropdownSearches.forEach(input => {
    input.addEventListener('input', e => {

      // gets the search query, and the dropdown menu that the search input is in
      const query = e.target.value.toLowerCase();
      const accordion = e.target.closest('.accordion-body');
      const dropdown = e.target.closest('.dropdown-menu');
      const options = accordion 
        ? accordion.querySelectorAll('.option-item') 
        : dropdown.querySelectorAll('.option-item');

      // displays (or doesn't display) options based on the search query
      options.forEach(option => {
        const name = option.dataset.name || '';
        option.classList.toggle('d-none', !name.includes(query))
      });
    });
  });
});