function addFlashMessage(type, message) {
    const body = document.querySelector('body');
    const flashContainer = document.querySelector('.flash-messages');

    const alertClass = type === 'notice' ? 'alert-success' : 'alert-danger';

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

    const newPanel = document.createElement("div");
    const categories = window.categories
    newPanel.id = `item-panel-${index}`;
    newPanel.classList.add("item-panel");
    newPanel.innerHTML = `
    <h2>Item ${index}</h2>
    <div class="form-row">
        <div class="form-column">
            <label for="description_${index}">Brief Item Description:</label>
            <textarea class="form-textarea-sm" name="item_${index}[description]" id="description_${index}" placeholder="Enter item description"></textarea>
        </div>
        <div class="form-column">
                <label id="category-select">
                    Item Categories (select all that apply):
                </label>
                <div class="categories"  id="categories_${index}">
                    ${categories.map(category => 
                       `<input class="btn-check" type="checkbox" name="item_${index}[category][${category.value}]" id="item_${index}_${category.value}" value="${category.value}"/>
                        <label class="btn" for="item_${index}_${category.value}">
                            ${category.text}
                        </label>`).join("")}
                </div>
        </div>
    </div>
    <div class="form-row">
        <div class="form-column">
            <label for="item_cost_${index}">Product code:</label>
            <input class="form-input-sm" type="text" name="item_${index}[item_cost]" id="item_cost_${index}" placeholder="Enter product code">
        </div>
        <div class="form-column">
            <label for="item_url_${index}">Item URL:</label>
            <input class="form-input-sm" type="text" name="item_${index}[item_url]" id="item_url_${index}" placeholder="Enter item URL">
        </div>
    </div>
    <div class="form-row">
        <div class="form-column">
            <label for="quantity_${index}">Quantity:</label>
            <input class="form-input-sm" type="number" name="item_${index}[quantity]" id="quantity_${index}" placeholder="Enter quantity">
        </div>
        <div class="form-column">
            <label for="unit_cost_${index}">Unit cost (£):</label>
            <input class="form-input-sm" type="number" name="item_${index}[unit_cost]" id="unit_cost_${index}" placeholder="Enter unit cost">
        </div>
        <div class="form-column">
            <label for="vat_included_${index}">VAT included in unit cost (or not necessary for this item):</label>
            <select class="form-select-sm" name="item_${index}[vat_included]" id="vat_included_${index}">
                <option value="" selected>Choose option</option>
                <option value="yes">Yes</option>
                <option value="no">No</option>
            </select>
        </div>
    </div>
    <div class="form-column">
        <button type="button" id="rm-panel-btn-${index}" class="rm-item-btn">Remove this item</button>
    </div>
    `;

    form.insertBefore(newPanel, addItemButton);
    addFlashMessage("notice", "New Item Panel added. Please fill out the details for this item.");
}

function removeItemPanelOnClick(e) {
    const target = e.target.closest(".rm-item-btn"); // Or any other selector.

    if(target){
        const panelId = target.id.replace("rm-panel-btn-", "item-panel-");
        const panelNo = panelId.replace("item-panel-", "");
        const panel = document.getElementById(panelId);
        if (!panel) {
            return;
        }

        panel.remove();
        updateTotalQuantity();
        addFlashMessage("alert", `Item Panel ${panelNo} Removed.`);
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
                    // html will be json rows of id, name, code, trusted (true / false):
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

function bindOnceForElement(element, eventName, handler, key) {
    if (!element || element.dataset[key] === "true") {
        return;
    }

    element.addEventListener(eventName, handler);
    element.dataset[key] = "true";
}

let delegatedRemoveHandlerBound = false;

// Initialize event listeners for the purchase form, ensuring each is only bound once.
function initializePurchaseForm() {
    const addItemButton = document.getElementById("add-item-btn");
    bindOnceForElement(addItemButton, "click", addItemPanel, "addItemBound");

    const supplierInput = document.getElementById("supplier");
    bindOnceForElement(supplierInput, "input", debouncedSupplierSearch, "supplierSearchBound");
    bindOnceForElement(supplierInput, "input", debouncedElemUpdate, "supplierToggleBound");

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
