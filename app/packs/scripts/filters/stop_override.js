/**
 * synchronises the split/merged filters when moving between large and small res
 * (basically just a quality of life thing, just in case)
 */

document.addEventListener('turbo:load', () => {
  const searchForm = document.getElementById('search-form');
  if (!searchForm) return;

  // listen for changes
  ['change', 'input'].forEach(eventType => {
    searchForm.addEventListener(eventType, (e) => {
      const target = e.target;
      
      // if it's not a prefixed filter input, ignore
      if (!target.id || (!target.id.startsWith('split-') && !target.id.startsWith('merged-'))) return;

      // find which is the hidden "twin" element
      const isSplit = target.id.startsWith('split-');
      const hiddenPrefix = isSplit ? 'merged-' : 'split-';
      const hiddenId = target.id.replace((isSplit ? 'split-' : 'merged-'), hiddenPrefix);
      const hiddenElement = document.getElementById(hiddenId);

      // update the hidden "twin" element
      if (target.type === 'checkbox' || target.type === 'radio') {
        hiddenElement.checked = target.checked;
      } else {
        hiddenElement.value = target.value;
      }
    });
  });
});