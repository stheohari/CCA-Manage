/**
 * allows entering range and date inputs to filter the data live
 */

document.addEventListener('turbo:load', () => {
  const rangeInputs = document.querySelectorAll('.range-input, .date-input');
  let timer;

  rangeInputs.forEach(input => {
    ['input', 'change'].forEach(eventType => {
      input.addEventListener(eventType, e => {
        clearTimeout(timer);
        timer = setTimeout(() => {
          e.target.closest('form')?.requestSubmit();
        }, 100);
      });
    });
  });
});