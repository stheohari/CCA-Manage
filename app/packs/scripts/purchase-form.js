function addFlashMessage(type, message) {
    const body = document.querySelector('body');
    const flashContainer = document.querySelector('.flash-messages');

    const alertClass = type === 'notice' ? 'alert-success' : (type === 'warning' ? 'alert-warning' : 'alert-danger');

    const alertDiv = document.createElement('div');
    alertDiv.className = `alert ${alertClass} alert-dismissible fade show`;
    alertDiv.setAttribute('role', 'alert');
    alertDiv.innerHTML = `
        ${message}
        <button type="button" class="btn-close ms-1 m-auto" data-bs-dismiss="alert" aria-label="Close"></button>
    `;

    if (flashContainer) {
        flashContainer.appendChild(alertDiv);
    } else {
        const newFlashContainer = document.createElement('div');
        newFlashContainer.className = 'flash-messages';
        newFlashContainer.setAttribute('role', 'alert');
        newFlashContainer.setAttribute('aria-live', 'polite');
        newFlashContainer.appendChild(alertDiv);
        body.appendChild(newFlashContainer);
    }

    setTimeout(() => {
        alertDiv.classList.remove('show');
        alertDiv.classList.add('hide');
        alertDiv.addEventListener('transitionend', () => alertDiv.remove());
    }, 5000); // 5 seconds
}

function addItemPanel() {
    const form = document.getElementById("new-purchase-form");
    const addItemButton = document.getElementById("add-item-btn");
    if (!form || !addItemButton) {
        return;
    }

    const existingIndexes = Array.from(form.getElementsByClassName("item-panel"))
        .map((panel) => panel.id.match(/item-panel-(\d+)/))
        .filter((match) => match)
        .map((match) => Number.parseInt(match[1], 10));
    const index = (Math.max(0, ...existingIndexes) || 0) + 1;

    // add header tab to row
    const newHeader = document.createElement("li");
    newHeader.classList.add("nav-item");
    newHeader.setAttribute("role", "presentation");
    newHeader.id = `header-${index}`;
    newHeader.innerHTML = `
        <button id="activer-${index}" class="nav-link" type="button" role="tab" data-bs-toggle="tab" data-bs-target="#id${index}">
            Item ${index}
        </button>
    `;
    const headerContainer = document.getElementById("item-panels-header");
    if (headerContainer) {
        headerContainer.appendChild(newHeader);
    }

    // add item panel attached to header
    const newItemPanel = document.createElement("div");
    newItemPanel.classList.add("tab-pane", "fade");
    newItemPanel.setAttribute("role", "tabpanel");
    newItemPanel.id = `id${index}`;
    newItemPanel.innerHTML = `
        <div class="item-panel" id="item-panel-${index}">
            <div class="form-row">
                <div class="form-column">
                    <label for="description_${index}">Brief Item Description:</label>
                    <textarea class="form-textarea-sm" name="item_${index}[description]" id="description_${index}" placeholder="Enter item description" aria-required="true"></textarea>
                </div>
                <fieldset class="form-column">
                    <legend>Item Categories (select all that apply):</legend>
                    <div class="categories" id="categories_${index}">
                        ${window.categories.map(category => `
                            <input class="btn-check" type="checkbox" name="item_${index}[category][${category.value}]"
                                id="item_${index}_${category.value}" value="${category.value}">
                            <label class="btn" for="item_${index}_${category.value}">${category.text}</label>
                        `).join('')}
                    </div>
                </fieldset>
            </div>
            <div class="form-row">
                <div class="form-column">
                    <label for="custom_category_input_${index}">Custom categories (optional):</label>
                    <div class="custom-category-field" id="custom_category_field_${index}">
                        <div class="custom-category-chips" id="custom_category_chips_${index}"></div>
                        <input class="form-input-sm custom-category-entry" type="text"
                               id="custom_category_input_${index}" data-index="${index}"
                               placeholder="Type a category and press Enter" maxlength="50">
                        <small class="text-muted">Press Enter or comma to add. Custom categories show alongside the predefined ones.</small>
                    </div>
                </div>
            </div>
            <div class="form-row">
                <div class="form-column">
                    <label for="item_cost_${index}">Product code:</label>
                    <input class="form-input-sm" type="text" name="item_${index}[item_cost]" id="item_cost_${index}" placeholder="Enter product code" aria-required="true">
                </div>
                <div class="form-column">
                    <label for="item_url_${index}">Item URL:</label>
                    <input class="form-input-sm" type="text" name="item_${index}[item_url]" id="item_url_${index}" placeholder="Enter item URL" aria-required="true">
                </div>
            </div>
            <div class="form-row">
                <div class="form-column">
                    <label for="quantity_${index}">Quantity:</label>
                    <input class="form-input-sm" type="number" name="item_${index}[quantity]" id="quantity_${index}" placeholder="Enter quantity" min="0" step="any" aria-required="true">
                </div>
                <div class="form-column">
                    <label for="unit_cost_${index}">Unit cost (£):</label>
                    <input class="form-input-sm" type="number" name="item_${index}[unit_cost]" id="unit_cost_${index}" placeholder="Enter unit cost" min="0" step="any" aria-required="true">
                </div>
                <div class="form-column">
                    <label for="vat_included_${index}">VAT included in unit cost (or not necessary for this item):</label>
                    <select class="form-select-sm" name="item_${index}[vat_included]" id="vat_included_${index}" aria-required="true">
                        <option value="" selected>Choose option</option>
                        <option value="yes">Yes</option>
                        <option value="no">No</option>
                    </select>
                </div>
            </div>
            ${index > 1 ? `
                <div class="form-row">
                    <div class="form-column">
                        <button class="rm-item-btn" type="button" id="rm-panel-btn-${index}">Remove this item</button>
                    </div>
                </div>
            ` : ''}
        </div>
    `;
    const panelContainer = document.getElementById("item-panels-container");
    if (panelContainer) {
        panelContainer.appendChild(newItemPanel);
    }

    addFlashMessage("notice", "New Item Panel added. Please fill out the details for this item.");
}

function removeItemPanelOnClick(e) {
    const target = e.target.closest(".rm-item-btn"); // Or any other selector.

    if(target){
        const panelId = target.id.replace("rm-panel-btn-", "id");
        const panelNo = panelId.replace("id", "");
        const panel = document.getElementById(panelId);
        if (!panel) {
            return;
        }

        const headerId = target.id.replace("rm-panel-btn-", "header-");
        const header = document.getElementById(headerId);
        if (!header) {
            console.log("header id: " + headerId);
            return;
        }

        panel.remove();
        header.remove();

        // get id of first item panel to select first remaining item panel when this one is deleted
        firstItemPanel = document.querySelector(".item-panel");
        if (!firstItemPanel) {
            return;
        }
        const firstPanelNo = firstItemPanel.id.replace("item-panel-", "");
        const initHeader = document.getElementById(`activer-${firstPanelNo}`);
        initHeader.classList.add("active");
        const initPanel = document.getElementById(`id${firstPanelNo}`);
        initPanel.classList.add("active", "show");

        updateTotalQuantity();
        addFlashMessage("alert", `Item ${panelNo} Removed.`);
    }
}

function debounce(func, delay) {
    let timeoutId;
    return function(...args) {
        clearTimeout(timeoutId);
        timeoutId = setTimeout(() => func.apply(this, args), delay);
    };
}

const debouncedSupplierSearch = debounce(function() {
    const searchTerm = encodeURIComponent(this.value.trim()).replaceAll(".", "%2E");
    const optionsContainer = document.getElementById("suppliers");

    if (searchTerm.length > 0) {
        fetch(`/api/suppliers/${searchTerm}/5`, {
            method: "GET",
            headers: {
                "Accept": "text/html",
            },
        })
            .then((response) => response.json())
            .then((json) => {
                let options = [];
                if (json.length !== 0) {
                    // HTML will be json rows of id, name, code, trusted (true / false):
                    options = json.map(supplier => {
                        let option = new Option();
                        option.id = supplier.id;
                        option.value = supplier.supplier_code + " " + (supplier.trusted ? "(Trusted)" : "(Not trusted)");
                        option.text = `Code: ${supplier.supplier_name}, ID: ${supplier.id} }`;
                        return option;
                    });
                }
                let otherOption = new Option();
                otherOption.value = "Other";
                otherOption.text = `supplier not listed`;
                options.push(otherOption);

                optionsContainer.replaceChildren(...options);
            })
            .catch((error) => {
                console.error("Error:", error);
            });

    }
}, 300);

const debouncedElemUpdate = debounce(function() {
    const val = this.value.toString();

    if (val === "Other") {
        const elems = document.getElementsByClassName("other");
        for (let elem of elems) {
            elem.style.display = "flex";
        }
    } else if (val.includes("(Not trusted)")) {
        const elem = document.getElementById("reason");
        elem.style.display = "flex";
    } else {
        const elems = document.getElementsByClassName("other");
        for (let elem of elems) {
            elem.style.display = "none";
        }
    }
}, 300);

function syncSupplierDependentFields() {
    const supplierInput = document.getElementById("supplier");
    if (!supplierInput) {
        return;
    }

    const val = supplierInput.value.toString();
    if (val === "Other") {
        const elems = document.getElementsByClassName("other");
        for (let elem of elems) {
            elem.style.display = "flex";
        }
    } else if (val.includes("(Not trusted)")) {
        const elems = document.getElementsByClassName("other");
        for (let elem of elems) {
            elem.style.display = "none";
        }
        const elem = document.getElementById("reason");
        if (elem) {
            elem.style.display = "flex";
        }
    } else {
        const elems = document.getElementsByClassName("other");
        for (let elem of elems) {
            elem.style.display = "none";
        }
    }
}

function handleRiskAssessmentChange() {
    const val = this.value.toString();
    const elem = document.getElementById("risk-ass");
    if (!elem) {
        return;
    }

    if (val === "no") {
        elem.style.display = "flex";
    } else {
        elem.style.display = "none";
    }
}

function handleTechFileChange() {
    const val = this.value.toString();
    const elem = document.getElementById("tech-file");
    if (!elem) {
        return;
    }

    if (val === "yes") {
        elem.style.display = "flex";
    } else {
        elem.style.display = "none";
    }
}

function displayPurposeOnBudgetSelection() {
    const budgetSelect = document.getElementById("budget");
    if (!budgetSelect) {
        return;
    }

    const selectedBudgetId = parseInt(budgetSelect.value, 10);
    const purposeContainer = document.getElementById("budget-purpose");
    const purposeText = document.getElementById("budget-purpose-text");
    
    if (!purposeContainer || !purposeText) {
        return;
    }

    if (!selectedBudgetId || !window.budgets) {
        purposeContainer.style.display = "none";
        purposeText.textContent = "";
        return;
    }

    const selectedBudget = window.budgets.find(budget => budget.id === selectedBudgetId);
    
    if (selectedBudget && selectedBudget.purpose) {
        purposeText.textContent = selectedBudget.purpose;
        purposeContainer.style.display = "flex";
    } else {
        purposeContainer.style.display = "none";
        purposeText.textContent = "";
    }
}

function bindOnceForElement(element, eventName, handler, key) {
    if (!element || element.dataset[key] === "true") {
        return;
    }

    element.addEventListener(eventName, handler);
    element.dataset[key] = "true";
}

let delegatedRemoveHandlerBound = false;

// Calculate total cost from all items in the form
function calculateTotalCost() {
    const form = document.getElementById("new-purchase-form");
    if (!form) return 0;

    let total = 0;
    const itemPanels = form.querySelectorAll('.item-panel');

    itemPanels.forEach(panel => {
        const match = panel.id.match(/item-panel-(\d+)/);
        if (!match) return;

        const index = match[1];
        const quantity = parseFloat(document.getElementById(`quantity_${index}`)?.value || 0);
        const unitCost = parseFloat(document.getElementById(`unit_cost_${index}`)?.value || 0);
        const vatIncluded = document.getElementById(`vat_included_${index}`)?.value;

        if (!isNaN(quantity) && !isNaN(unitCost) && quantity > 0 && unitCost >= 0) {
            let itemTotal = quantity * unitCost;
            // Apply VAT multiplier if not included
            if (vatIncluded === 'no') {
                itemTotal *= 1.2;
            }
            total += itemTotal;
        }
    });

    return total;
}

// Check if submitting the form would overspend the selected budget
function checkBudgetOverspend() {
    const form = document.getElementById("new-purchase-form");
    if (!form) return null;

    const budgetSelect = document.getElementById("budget");
    if (!budgetSelect || !budgetSelect.value) return null;

    const selectedBudgetId = budgetSelect.value;
    const budgetsData = form.dataset.budgets;
    if (!budgetsData) return null;

    try {
        const budgets = JSON.parse(budgetsData);
        const budget = budgets[selectedBudgetId];
        if (!budget) return null;

        const totalCost = calculateTotalCost();
        const remainingBudget = budget.remaining;

        if (totalCost > remainingBudget) {
            return {
                overage: totalCost - remainingBudget,
                remaining: remainingBudget,
                cost: totalCost
            };
        }
    } catch (e) {
        console.error("Error parsing budgets data:", e);
    }

    return null;
}

// Handle form submission with overspend confirmation
function handleFormSubmit(e) {
    const overspend = checkBudgetOverspend();

    if (overspend) {
        e.preventDefault();

        const formattedOverage = new Intl.NumberFormat('en-GB', {
            style: 'currency',
            currency: 'GBP'
        }).format(overspend.overage);

        const formattedRemaining = new Intl.NumberFormat('en-GB', {
            style: 'currency',
            currency: 'GBP'
        }).format(overspend.remaining);

        const formattedCost = new Intl.NumberFormat('en-GB', {
            style: 'currency',
            currency: 'GBP'
        }).format(overspend.cost);

        const message = `⚠️ Budget Warning!\n\n` +
                       `This purchase (${formattedCost}) would exceed your selected budget by ${formattedOverage}.\n` +
                       `Remaining budget available: ${formattedRemaining}\n\n` +
                       `Do you want to continue anyway?`;

        if (confirm(message)) {
            // User confirmed, submit the form
            e.target.removeEventListener('submit', handleFormSubmit);
            e.target.submit();
        }
    }
}

// Initialize event listeners for the purchase form, ensuring each is only bound once.
function initializePurchaseForm() {
    const addItemButton = document.getElementById("add-item-btn");
    bindOnceForElement(addItemButton, "click", addItemPanel, "addItemBound");

    const supplierInput = document.getElementById("supplier");
    bindOnceForElement(supplierInput, "input", debouncedSupplierSearch, "supplierSearchBound");
    bindOnceForElement(supplierInput, "input", debouncedElemUpdate, "supplierToggleBound");

    const budgetSelect = document.getElementById("budget");
    bindOnceForElement(budgetSelect, "change", displayPurposeOnBudgetSelection, "budgetPurposeBound");
    displayPurposeOnBudgetSelection();

    const riskAssessmentSelect = document.getElementById("risk-ass-covered");
    bindOnceForElement(riskAssessmentSelect, "change", handleRiskAssessmentChange, "riskBound");
    if (riskAssessmentSelect) {
        handleRiskAssessmentChange.call(riskAssessmentSelect);
    }

    const techFileSelect = document.getElementById("tech-file-needed");
    bindOnceForElement(techFileSelect, "change", handleTechFileChange, "techBound");
    if (techFileSelect) {
        handleTechFileChange.call(techFileSelect);
    }

    syncSupplierDependentFields();

    if (!delegatedRemoveHandlerBound) {
        document.addEventListener("click", removeItemPanelOnClick);
        delegatedRemoveHandlerBound = true;
    }

    document.getElementById("new-purchase-form")
        ?.addEventListener("input", function(e) {
            if (e.target.matches('input[id^="quantity_"]')) {
                updateTotalQuantity();
            }
        });

    // Add submit handler for overspend check
    const form = document.getElementById("new-purchase-form");
    if (form && !form.dataset.overspendCheckBound) {
        form.addEventListener("submit", handleFormSubmit);
        form.dataset.overspendCheckBound = "true";
    }

    updateTotalQuantity();
}

function updateTotalQuantity() {
    const form = document.getElementById("new-purchase-form");
    if (!form) return;

    const quantityInputs = form.querySelectorAll('input[id^="quantity_"]');
    let total = 0;
    quantityInputs.forEach(input => {
        const val = parseFloat(input.value);
        if (!isNaN(val)) total += val;
    });

    const totalField = document.getElementById("no_of_items");
    if (totalField) totalField.value = total > 0 ? total : '';
}

document.addEventListener("turbo:load", initializePurchaseForm);
document.addEventListener("turbo:render", initializePurchaseForm)

// REQ-09A: tag-style custom category input. Type a value, press Enter
// or comma, and it becomes a chip. Each chip carries a hidden input so
// it submits as item_<index>[custom_categories][].
function addCustomCategoryChip(index, rawValue) {
  const value = rawValue.trim().slice(0, 50);
  if (!value) return false;

  const chips = document.getElementById(`custom_category_chips_${index}`);
  if (!chips) return false;

  // no exact duplicates within the same item
  const existing = Array.from(
    chips.querySelectorAll('input[type="hidden"]')
  ).map((input) => input.value);
  if (existing.includes(value)) return false;

  const chip = document.createElement('span');
  chip.className = 'custom-category-chip';

  const label = document.createElement('span');
  label.className = 'chip-label';
  label.textContent = value;

  const remove = document.createElement('button');
  remove.type = 'button';
  remove.className = 'chip-remove';
  remove.setAttribute('aria-label', `Remove ${value}`);
  remove.textContent = '\u00D7';

  const hidden = document.createElement('input');
  hidden.type = 'hidden';
  hidden.name = `item_${index}[custom_categories][]`;
  hidden.value = value;

  chip.appendChild(label);
  chip.appendChild(remove);
  chip.appendChild(hidden);
  chips.appendChild(chip);
  return true;
}

// Enter or comma turns the typed text into a chip.
document.addEventListener('keydown', (event) => {
  const target = event.target;
  if (!(target instanceof HTMLInputElement)) return;
  if (!target.classList.contains('custom-category-entry')) return;
  if (event.key !== 'Enter' && event.key !== ',') return;

  event.preventDefault();
  const index = target.dataset.index;
  if (addCustomCategoryChip(index, target.value)) {
    target.value = '';
  }
});

// Clicking the x on a chip removes it.
document.addEventListener('click', (event) => {
  const target = event.target;
  if (!(target instanceof HTMLElement)) return;
  const removeBtn = target.closest('.chip-remove');
  if (!removeBtn) return;

  const chip = removeBtn.closest('.custom-category-chip');
  if (chip) chip.remove();
});

// If the student typed a value but did not press Enter, keep it instead
// of silently dropping it on submit. Capture phase so this runs before
// Turbo serialises the form.
document.addEventListener(
  'submit',
  (event) => {
    const form = event.target;
    if (!(form instanceof HTMLFormElement)) return;

    form.querySelectorAll('.custom-category-entry').forEach((entry) => {
      if (entry.value.trim()) {
        addCustomCategoryChip(entry.dataset.index, entry.value);
        entry.value = '';
      }
    });
  },
  true
);

// Clear stale tech-file / risk-ass URL when the user toggles the dropdown back
document.addEventListener('change', (event) => {
  const target = event.target;
  if (!(target instanceof HTMLSelectElement)) return;

  if (target.id === 'tech-file-needed' && target.value === 'no') {
    const input = document.getElementById('tech-file-url');
    if (input) input.value = '';
  }
  if (target.id === 'risk-ass-covered' && target.value === 'yes') {
    const input = document.getElementById('risk-ass-url');
    if (input) input.value = '';
  }
});
