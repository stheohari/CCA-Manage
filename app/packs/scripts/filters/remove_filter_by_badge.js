/**
 * removes active filters when clicking on its relevant badge.
 * looks like a lot, but really is just a lot of text.
 * synchronises changes between split + merged menus
 */

document.addEventListener('click', e => {
    const badge = e.target.closest('.filter-badge');
    if (!badge) return;

    e.preventDefault();

    let cbSelectors;
    let inputElements;

    // clear everything
    if (badge.id === 'clear-all-badge') {
        cbSelectors = [
            '.bool-checkbox',
            '.multiselect-box'
        ];
        inputElements = [
            '.range-input',
            '.date-input',
            '.filter-bar-search',
        ];
        destroyTrace(`.hidden-trace-input`)
        nullifyInputs(inputElements);
        deselectCheckboxes(cbSelectors);
        // clear only specific badge/s
    } else {
        const attr = badge.dataset.filterAttribute;
        const val = badge.dataset.filterValue;
        if (attr.startsWith("trace_")) {
            // both array and single value just in case,
            // though should always be array I think?
            destroyTrace(`input[name="q[${attr}][]"][value="${val}"],
                                     input[name="q[${attr}]"][value="${val}"]`)
        } else {
            cbSelectors = [
                `input[name="q[${attr}]"][value="${val}"]`,
                `input[name="q[${attr}][]"][value="${val}"]`
            ];
            inputElements = [
                `input[type="number"][name="q[${attr}]"]`,
                `input[type="date"][name="q[${attr}]"]`
            ];
            nullifyInputs(inputElements);
            deselectCheckboxes(cbSelectors);
        }

    }

});

function nullifyInputs(inputElements) {
    const inputs = document.querySelectorAll(inputElements.join(', '));
    inputs.forEach(input => {
        input.value = '';
        input.dispatchEvent(new Event('input', {bubbles: true}));

    });
}

function deselectCheckboxes(cbSelectors) {
    const checkboxes = document.querySelectorAll(cbSelectors.join(', '));
    checkboxes.forEach(input => {
        input.checked = false;
        input.dispatchEvent(new Event('change', {bubbles: true}));
    });
}

function destroyTrace(traceSelector) {
    const traceInputs = document.querySelectorAll(traceSelector)
    traceInputs.forEach(traceInput => {
        traceInput.disabled = true
        traceInput.dispatchEvent(new Event('change', {bubbles: true}));
        traceInput.remove()
    })



}