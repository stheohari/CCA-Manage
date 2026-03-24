/**
 * enables live searching functionality (for enhanced user experience)
 *    only sends requests every 200ms, so as not to overload the server
 * also makes filters and searches persist when being sorting. without this,
 *    sorting after filtering/searching will remove the search/filters
 */

document.addEventListener('turbo:load', () => {
  // for the live search
  const rangeInputs = document.querySelectorAll('.range-input');
  let timer;

  rangeInputs.forEach(input => {
    input.addEventListener('input', e => {
      clearTimeout(timer);
      timer = setTimeout(() => {
        e.target.closest('form')?.requestSubmit();
      }, 200);
    });
  });
});