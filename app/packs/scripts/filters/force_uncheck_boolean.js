/**
 * forces boolean filter partial to act like it has radio buttons.
 * used checkboxes instead of radios so that all filter partials follow the same logic (mostly)
 */

document.addEventListener('turbo:load', () => {
  const boolCheckboxes = document.querySelectorAll('.bool-checkbox');
  
  boolCheckboxes.forEach(checkbox => {
    checkbox.addEventListener('change', e => {
      
      if (e.target.checked) {
        const container = e.target.closest('.options-container');
        container.querySelectorAll('.bool-checkbox').forEach(cb => {

          // if checked, force other option/s to be unchecked
          if (cb !== e.target && cb.checked) {
            cb.checked = false;
            cb.dispatchEvent(new Event('change', { bubbles: true })); 
          }
        });
      }
      
      e.target.closest('form')?.requestSubmit();
    });
  });
});