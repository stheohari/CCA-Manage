import {Controller} from "@hotwired/stimulus";
import SelectDragPlugin from "@01coder/chartjs-plugin-selectdrag";


export function submitDateForm(startDate, endDate) {
    // handle ransack form upload when this changes
    const form = document.getElementById("search-form");
    if (!form) return;
    document.getElementById("timeline-start-date").value = startDate.toISOString();
    document.getElementById("timeline-end-date").value = endDate.toISOString();
    form.requestSubmit();
}


export function dateToDateTimeLocal(date) {
    // https://stackoverflow.com/a/61082536
    let newDate = new Date(date.getTime())
    newDate.setMinutes(newDate.getMinutes() - newDate.getTimezoneOffset());
    return newDate.toISOString().slice(0, 16)
}

export function dateTimeLocalToDate(input) {
    if (!input) return new Date()
    const [datePart, timePart] = input.split("T");
    const [year, month, day] = datePart.split("-");
    const [hours, minutes] = timePart.split(":");
    return new Date(year, month - 1, day, hours, minutes)
}

export function addFilter(form, key, value) {
    const duplicateInput = document.querySelector(`form input[name="q[trace_${key}_eq][]"][value="${value}"]`);
    if (duplicateInput) return;

    const input = document.createElement('input');
    input.type = 'hidden';
    input.name = `q[trace_${key}_eq][]`
    input.value = value
    input.classList.add("hidden-trace-input")

    input.addEventListener('change', (e) => e.target.closest('form')?.requestSubmit())
    form.appendChild(input)
}


document.addEventListener("turbo:load", () => {
    const form = document.getElementById("search-form");
    if (!form) return;
    //when we create a badge from the initial page load, we need it to create a hidden
    //input that attaches to the url params - this is needed so we can delete it again
    //a touch contrived but this is the only way for it to work with the existing filter code
    const filters = document.querySelectorAll(".audit-filters .filter-badge")
    filters.forEach((filter) => {
        console.log("Adding Filter")
        const attribute = filter.dataset.filterAttribute
        const value = filter.dataset.filterValue
        if (!attribute || !value) {
            return;
        }
        if (!attribute.startsWith("trace_")) return
        const [, key] = attribute.split("_")
        addFilter(form, key, value)
    })

})

export function jsonDataToChartFormat(data) {
    return data.map((values) => [new Date(values[0]), values[1]])
}
export function jsonDataToNativeChartFormat(data) {
    // we have to sort it as well as chartjs does not do that for you
    return data.map((values) => {return {x: new Date(values[0]), y: values[1]}}).sort((a, b) => a.x - b.x)
}

export function setSelection(start, end) {
    const chart = Chartkick.charts["interactive-timeline"]?.getChartObject()
    if (chart) SelectDragPlugin.setSelection(chart, [start.getTime(), end.getTime()])
}

export function setChartByDateInput() {
    let startString = document.getElementById("audit-start-date-input").value
    let endString = document.getElementById("audit-end-date-input").value
    let startDate = dateTimeLocalToDate(startString)
    let endDate = dateTimeLocalToDate(endString)
    if (startDate >= endDate) return;
    setSelection(startDate, endDate)

}