/**
 * removes active filters when clicking on its relevant badge.
 * looks like a lot, but really is just a lot of text.
 * synchronises changes between split + merged menus
 */

document.addEventListener('click', e => {
  const badge = e.target.closest('.filter-badge');
  if (!badge) return;

  e.preventDefault();

  // get the attribute and value of the filter badge
  const attr = badge.dataset.filterAttribute;
  const val = badge.dataset.filterValue;

  // deselect checkbox selectors (multiselect, boolean)
  const cbSelectors = [
    `input[name="q[${attr}]"][value="${val}"]`,
    `input[name="q[${attr}][]"][value="${val}"]`
  ];
  const checkboxes = document.querySelectorAll(cbSelectors.join(', '));
  checkboxes.forEach(input => {
    input.checked = false;
    input.dispatchEvent(new Event('change', { bubbles: true })); 
  });

  // clear text inputs (range)
  const rangeInputs = document.querySelectorAll(
    `input[type="number"][name="q[${attr}]"]`
  );
  rangeInputs.forEach(input => {
    input.value = '';
    input.dispatchEvent(new Event('input', { bubbles: true }));
  });

  // clear inputs (date)
  const dateInputs = document.querySelectorAll(
    `input[type="date"][name="q[${attr}]"]`
  );
  dateInputs.forEach(input => {
    input.value = '';
    input.dispatchEvent(new Event('input', { bubbles: true }));
  });
});