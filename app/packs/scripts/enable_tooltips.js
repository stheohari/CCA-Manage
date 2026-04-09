/**
 * simple script that makes tooltips functional, shortened from the bs documentation
 */

import { Tooltip } from 'bootstrap';

document.addEventListener('turbo:load', () => {
  const tooltipTriggers = document.querySelectorAll('[data-bs-toggle="tooltip"]')
  tooltipTriggers.forEach(triggerEl => new Tooltip(triggerEl));
});