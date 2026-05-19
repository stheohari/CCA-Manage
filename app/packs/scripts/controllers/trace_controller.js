import { Controller } from "@hotwired/stimulus"
import { addFilter } from "../audit_utils";
import getDocumentElement from "@popperjs/core/lib/dom-utils/getDocumentElement";

export default class extends Controller {
    clickHandler(event) {
        const form = document.getElementById("search-form");
        if (!form) return;

        const dataset = event.currentTarget.dataset;
        const keys = Object.keys(dataset).filter(k => k !== 'action' && k !== 'controller');

        for (let i = 0; i < keys.length; i++) {
            let value = dataset[keys[i]]
            if (value.startsWith("[")) {
                let values = JSON.parse(value);
                for (let j = 0; j < values.length; j++) {
                    addFilter(form, keys[i], values[j])
                }
            } else {
                addFilter(form, keys[i], value)
            }
        }
        form.requestSubmit()
    }




}