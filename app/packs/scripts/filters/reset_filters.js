/**
 * resets the filters for select dropdowns and range dropdowns.
 * works on an individual basis - resetting one will not reset all filters.
 */

document.addEventListener('turbo:load', () => {
  const resetBtns = document.querySelectorAll('.reset-btn');
  
  resetBtns.forEach(btn => {
    btn.addEventListener('click', e => {

      // gets the dropdown menu that the clicked reset button resides in
      const dropdown = e.target.closest('.dropdown-menu');

      // deselect all selected options for this filter
      const checkboxes = dropdown.querySelectorAll('input[type="checkbox"]');
      checkboxes.forEach(cb => cb.checked = false);

      // reset ranges for this filter
      const rangeInputs = dropdown.querySelectorAll('.range-input');
      rangeInputs.forEach(i => i.value = '');

      // submit the reset
      e.target.closest('form').requestSubmit();
    });
  });
});