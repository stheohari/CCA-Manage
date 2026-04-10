/**
 * automatically dismisses flash messages (alerts) after 5 seconds
 */

document.addEventListener('turbo:render', () => {
  const alerts = document.querySelectorAll('.alert');
  alerts.forEach(alertEl => {
    setTimeout(() => {
      alertEl.classList.remove('show');
      setTimeout(() => {
        alertEl.remove();
      }, 500);
    }, 5000);
  });
});