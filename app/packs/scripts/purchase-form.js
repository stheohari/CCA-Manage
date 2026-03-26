function addItemPanel() {
    const form = document.getElementById("new-purchase-form");
    const addItemButton = document.getElementById("add-item-btn");
    const index = form.getElementsByClassName("item-panel").length + 1;

    const newPanel = document.createElement("div");
    const categories = window.categories
    newPanel.id = `item-panel-${index}`;
    newPanel.classList.add("item-panel");
    newPanel.innerHTML = `
    <h2>Item ${index}</h2>
    <div class="form-row">
        <div class="form-column">
            <label for="description">Brief Item Description:</label>
            <textarea class="form-textarea-sm" name="description_${index}" id="description" placeholder="Enter item description"></textarea>
        </div>
        <div class="form-column">
                <label for="categories" id="category-select">
                    Item Categories (control or command click a category to select multiple):
                </label>
                <select name="categories_${index}" id="categories" size="3" multiple>
                    ${categories.map(category => `<option value="${category.value}">${category.text}</option>`).join("")}
                </select>
        </div>
    </div>
    <div class="form-row">
        <div class="form-column">
            <label for="item_cost">Product code:</label>
            <input class="form-input-sm" type="text" name="item_cost_${index}" id="item_cost" placeholder="Enter product code">
        </div>
        <div class="form-column">
            <label for="item_url">Item URL:</label>
            <input class="form-input-sm" type="text" name="item_url_${index}" id="item_url" placeholder="Enter item URL">
        </div>
    </div>
    <div class="form-row">
        <div class="form-column">
            <label for="quantity">Quantity:</label>
            <input class="form-input-sm" type="number" name="quantity_${index}" id="quantity" placeholder="Enter quantity">
        </div>
        <div class="form-column">
            <label for="unit_cost">Unit cost (£):</label>
            <input class="form-input-sm" type="number" name="unit_cost_${index}" id="unit_cost" placeholder="Enter unit cost">
        </div>
        <div class="form-column">
            <label for="vat_included">VAT included:</label>
            <select class="form-select-sm" name="vat_included_${index}" id="vat_included">
                <option selected>Choose option</option>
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
    alert("New Item Panel added. Please fill out the details for this item.");
}

document.getElementById("add-item-btn").addEventListener("click", addItemPanel);

document.addEventListener("click", function(e){
    const target = e.target.closest(".rm-item-btn"); // Or any other selector.

    if(target){
        const panelId = target.id.replace("rm-panel-btn-", "item-panel-");
        document.getElementById(panelId).remove();
    }
});

function debounce(func, delay) {
    let timeoutId;
    return function(...args) {
        clearTimeout(timeoutId);
        timeoutId = setTimeout(() => func.apply(this, args), delay);
    };
}

const debouncedSearch = debounce(function() {
    const searchTerm = encodeURIComponent(this.value.trim()).replaceAll(".", "%2E");
    const optionsContainer = document.getElementById("suppliers");

    if (searchTerm.length >= 0) {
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

document.getElementById("supplier").addEventListener("input", debouncedSearch);

document.getElementById("supplier").addEventListener("input", debouncedElemUpdate);

document.getElementById("risk-ass-covered").addEventListener("change", function() {
    const val = this.value.toString();
    const elem = document.getElementById("risk-ass");

    if (val === "no") {
        elem.style.display = "flex";
    } else {
        elem.style.display = "none";
    }
});

document.getElementById("tech-file-needed").addEventListener("change", function() {
    const val = this.value.toString();
    const elem = document.getElementById("tech-file");

    if (val === "yes") {
        elem.style.display = "flex";
    } else {
        elem.style.display = "none";
    }
});