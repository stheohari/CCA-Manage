/**
 * squashes (merges individual dropdowns into a single dropdown) filters when 
 *  there are too many filters to fit onto one line (which causes visual bugs).
 * loads header only once filters squashed (or not), so as to avoid flashing
 *  when loading the page.
 */

document.addEventListener('turbo:load', () => {
  const headerContainer = document.querySelector('.page-header-container');
  const filterContainer = document.querySelector('.filter-container');
  const filters = document.getElementById('split-filters');

  if (!headerContainer) return;
  
  if (!filterContainer || !filters) {
    headerContainer.classList.add('is-loaded');
    return;
  }

  // get elements to later find width of
  const search = document.getElementById('search');
  const sort = document.getElementById('sort-dropdown-toggle');
  let maximumWidth = 0;

  // runs whenever the window is resized
  new ResizeObserver(() => {
    // if turbo is doing turbo things
    if (filterContainer.offsetWidth === 0) return;

    // smaller resolutions always squash filters
    if (window.innerWidth < 768) {
      headerContainer.classList.add('is-loaded');
      return;
    }

    // calculate max width allowed for filter bar
    if (maximumWidth === 0) {
      const filterWidth = filters.offsetWidth;
      const searchWidth = search ? search.offsetWidth : 0;
      const sortWidth = sort ? sort.offsetWidth : 0;
      maximumWidth = filterWidth + searchWidth + sortWidth + 40;
    }

    // squash filters if they try to wrap in the container, then load header
    const isOverflowing = filterContainer.offsetWidth < maximumWidth;
    filterContainer.classList.toggle('is-squashed', isOverflowing);
    headerContainer.classList.add('is-loaded');
  }).observe(filterContainer);
});
