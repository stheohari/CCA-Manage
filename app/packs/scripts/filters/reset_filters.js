/**
 * resets the filters for select dropdowns and range dropdowns.
 * works on an individual basis - resetting one will not reset all filters.
 * syncs across split / merged menus
 */

document.addEventListener('turbo:load', () => {
  const resetBtns = document.querySelectorAll('.reset-btn');
  
  resetBtns.forEach(btn => {
    btn.addEventListener('click', e => {

      // gets the container that the clicked reset button resides in
      const accordion = e.target.closest('.accordion-body');
      const dropdown = e.target.closest('.dropdown-menu');
      const checkboxContainer = accordion ? accordion : dropdown;

      // deselect all selected options for this filter
      const checkboxes = checkboxContainer.querySelectorAll('input[type="checkbox"]');
      checkboxes.forEach(cb => {
        cb.checked = false;
        // carry over reset filters from desktop -> mobile and vice versa
        cb.dispatchEvent(new Event('change', { bubbles: true }));
      });

      // reset ranges for this filter
      const rangeInputs = checkboxContainer.querySelectorAll('.range-input');
      rangeInputs.forEach(i => {
        i.value = '';
        // carry over reset inputs from desktop -> mobile and vice versa
        i.dispatchEvent(new Event('input', { bubbles: true }));
      });

      // reset dates for this filter
      const dateInputs = checkboxContainer.querySelectorAll('.date-input');
      dateInputs.forEach(i => {
        i.value = '';
        // carry over reset inputs from desktop -> mobile and vice versa
        i.dispatchEvent(new Event('input', { bubbles: true }));
      });

      e.target.closest('form')?.requestSubmit();
    });
  });
});