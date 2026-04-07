/**
 * ensures that results per page option persists when filtering. without this,
 *   the chosen result limit will cease to exist once the user filters something
 */

document.addEventListener('turbo:load', () => {
  
  document.addEventListener('submit', e => {
    const form = e.target;
    if (form && form.id === 'search-form') {

      // grab the current limit from the url
      const urlParams = new URLSearchParams(window.location.search);
      const currentLimit = urlParams.get('per_page');

      if (currentLimit) {
        // if a limit exists, try to find a hidden field for the limit
        let hiddenLimit = form.querySelector('input[name="per_page"]');
        
        if (!hiddenLimit) {
          // no hidden field found, so make one ourselves
          hiddenLimit = document.createElement('input');
          hiddenLimit.type = 'hidden';
          hiddenLimit.name = 'per_page';
          form.appendChild(hiddenLimit);
        }
        
        hiddenLimit.value = currentLimit;
      }
    }
  }, true);  // true flag ensures that this runs before turbo intercepts it
});