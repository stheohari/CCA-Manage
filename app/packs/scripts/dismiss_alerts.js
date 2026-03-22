/**
 * automatically dismisses flash messages (alerts) after 5 seconds
 */

document.addEventListener('DOMContentLoaded', () => {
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