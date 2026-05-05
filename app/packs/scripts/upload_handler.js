/**
 * helps with the supplier CSV upload modal for suppliers
 * adds a progress bar when processing so the user knows something is happening
 */

document.addEventListener("turbo:submit-start", e => {
  // only trigger if the upload form has been submitted
  if (e.target.id === 'upload-form') {

    // don't allow anything to happen past this if there has been no input given
    const fileInput = e.target.querySelector('input[type="file"]');
    if (!fileInput || !fileInput.value) {
      e.preventDefault();
      return;
    }

    const submitBtn = document.getElementById('upload-submit-btn');
    const cancelBtn = document.getElementById('upload-cancel-btn');
    const progressContainer = document.getElementById('progress-container');
    const errorAlert = document.getElementById('error-alert');

    // disable buttons and show progress bar
    if (submitBtn) submitBtn.disabled = true;
    if (cancelBtn) cancelBtn.disabled = true;
    if (progressContainer) progressContainer.classList.remove('d-none');
    if (errorAlert) errorAlert.classList.add('d-none');
  }
})