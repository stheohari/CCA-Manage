/**
 * squashes (merges individual dropdowns into a single dropdown) filters when 
 *  there are too many filters to fit onto one line (which causes visual bugs).
 * loads filters only once filters squashed (or not), so as to avoid flashing
 *  when loading the page.
 */

let filterResizeObserver = null;

document.addEventListener('turbo:load', () => {
  // page header does/doesn't exist
  const headerContainer = document.querySelector('.page-header-container');
  if (!headerContainer) return;
  
  // filters do/don't exist
  const filterContainer = document.querySelector('.filter-bar-container');
  const filters = document.querySelector('.filters');
  const splitFilters = document.getElementById('split-filters');
  if (!filterContainer || !filters || !splitFilters) {
    if (filters) filters.classList.add('is-loaded');
    return;
  }

  // calculate widths
  const search = document.getElementById('search');
  const sort = document.getElementById('sort-dropdown-toggle'); 
  const originalDisplay = splitFilters.style.display;
  splitFilters.style.display = 'flex';
  const requiredFilterWidth = splitFilters.scrollWidth;
  splitFilters.style.display = originalDisplay;

  // runs whenever the window is resized
  filterResizeObserver = new ResizeObserver(() => {
    if (filterContainer.offsetWidth === 0) return;

    // smaller resolutions always squash filters
    if (window.innerWidth < 768) {
      filterContainer.classList.add('is-squashed');
      filters.classList.add('is-loaded');
      return;
    }

    // calculate max width allowed for filter bar
    const searchWidth = search ? search.offsetWidth : 0;
    const sortWidth = sort ? 200 : 0;
    const containerWidth = filterContainer.offsetWidth;
    const widthAllowed = containerWidth - searchWidth - sortWidth - 55;

    // width comparison against cached width
    const isOverflowing = requiredFilterWidth > widthAllowed;
    if (filterContainer.classList.contains('is-squashed') !== isOverflowing) {
      filterContainer.classList.toggle('is-squashed', isOverflowing);
    }
    filters.classList.add('is-loaded');
  });

  // custom observer to not trigger infinite loop
  filterResizeObserver.observe(filterContainer.parentElement || document.body);
});

// prevents multiple observers from running simultaneously
document.addEventListener('turbo:before-cache', () => {
  if (filterResizeObserver) {
    filterResizeObserver.disconnect();
    filterResizeObserver = null;
  }
});