/**
 * automatically dismisses flash messages (alerts) after 5 seconds
 */

document.addEventListener('turbo:load', () => {
  const alerts = document.querySelectorAll('.alert');
  alerts.forEach(alert => {
    setTimeout(() => {
      alert.classList.remove('show');
      setTimeout(() => {
        alert.remove();
      }, 500);
    }, 5000);
  });
});