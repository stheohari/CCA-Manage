import {Chart} from "chart.js";
import SelectDragPlugin from "@01coder/chartjs-plugin-selectdrag";

Chart.register(SelectDragPlugin)
//disable the autoDestroy with turbo
//we now manually destroy the chart if turbo is re-rendering it
//stops errors
Chartkick.config.autoDestroy = false;
//in other words, this code should run on page load and HMR, but not on subframes
document.addEventListener("turbo:frame-render", (event) => {
    for (const id in Chartkick.charts) {
        if (Chartkick.charts.hasOwnProperty(id)) {
            const chartkickInstance = Chartkick.charts[id];
            if (event.target.contains(chartkickInstance.element)) {
                chartkickInstance.destroy();
                delete Chartkick.charts[id];
            }
        }
    }

});
document.addEventListener("turbo:load", (event) => {
    let presets = document.getElementsByClassName("time-preset")
    for (let i = 0; i < presets.length; i++) {
        presets[i].addEventListener("click", presetClickHandler)
    }

    let traceButtons = document.getElementsByClassName("trace-btn")
    for (let i = 0; i < traceButtons.length; i++) {
        traceButtons[i].addEventListener("click", traceClickHandler)
    }
})




// manually set the callback - can't do it in the ruby for obvious reasons
// ...what a slog
// I think it has to be done with a custom plugin
// cause of HMR with race conditions between turbo and chartkick
// nightmare honestly
const AttachDragCallbackPlugin = {
    id: 'attachDragCallback',
    beforeInit: (chart) => {
        const containerId = chart.canvas.parentNode?.id;
        // only fire on the specific timeline chart
        if (containerId === "interactive-timeline") {
            chart.config.options.plugins.selectdrag.onSelectComplete = onSelectCompleteCallback;
        }
    }
};
Chart.register(AttachDragCallbackPlugin)
let onSelectCompleteCallback = (event) => {
    const startDate = new Date(event.range[0]);
    const endDate = new Date(event.range[1]);

    // set inputs when the values change
    document.getElementById("audit-start-date-input").value = dateToDateTimeLocal(startDate)
    document.getElementById("audit-end-date-input").value = dateToDateTimeLocal(endDate)
    submitDateForm(startDate, endDate)
};
document.addEventListener("input", dateInputInputEvent)
function dateInputInputEvent(event) {
    if (!(event.target.matches('#audit-start-date-input') || event.target.matches('#audit-end-date-input'))) {
        return;
    }
    let startString = document.getElementById("audit-start-date-input").value
    let endString = document.getElementById("audit-end-date-input").value
    let startDate = dateTimeLocalToDate(startString)
    let endDate = dateTimeLocalToDate(endString)
    if (startDate >= endDate) {
        return;
    }
    //update the ransack
    submitDateForm(startDate, endDate)
    //update the timeline
    setSelection(startDate, endDate)
}
function submitDateForm(startDate, endDate) {
    // handle ransack form upload when this changes
    const form = document.getElementById("search-form");
    if (!form) return;
    document.getElementById("timeline-start-date").value = startDate.toISOString();
    document.getElementById("timeline-end-date").value = endDate.toISOString();
    form.requestSubmit();
}


function setSelection(start, end) {
    const chart = Chartkick.charts["interactive-timeline"].getChartObject()
    SelectDragPlugin.setSelection(chart, [start.getTime(), end.getTime()])
}

function clearSelection() {
    const chart = Chartkick.charts["interactive-timeline"].getChartObject()
    SelectDragPlugin.clearSelection(chart)
}

function dateToDateTimeLocal(date) {
    // https://stackoverflow.com/a/61082536
    let newDate = new Date(date.getTime())
    newDate.setMinutes(newDate.getMinutes() - newDate.getTimezoneOffset());
    return newDate.toISOString().slice(0,16)
}

function dateTimeLocalToDate(input) {
    const [datePart, timePart] = input.split("T");
    const [year, month, day] = datePart.split("-");
    const [hours, minutes] = timePart.split(":");
    return new Date(year, month - 1, day, hours, minutes)
}

function presetClickHandler(event) {
    const startInput = document.getElementById("audit-start-date-input")
    const endInput = document.getElementById("audit-end-date-input")
    // if neither are provided, clear the selection
    if (!event.currentTarget.dataset.start && !event.currentTarget.dataset.end) {
        clearSelection();
        startInput.value = event.currentTarget.dataset.initialStart
        endInput.value = event.currentTarget.dataset.initialEnd
        submitDateForm(dateTimeLocalToDate(event.currentTarget.dataset.initialStart), dateTimeLocalToDate(event.currentTarget.dataset.initialEnd))
        return;
    }
    // for either/both end, if not present then use the value in the input
    let startDate = new Date()
    let endDate = new Date()
    if (event.currentTarget.dataset.start) {
        startDate = new Date(event.currentTarget.dataset.start*1000)
        startInput.value = dateToDateTimeLocal(startDate)
    } else {
        startDate = dateTimeLocalToDate(startInput.value)
    }
    if (event.currentTarget.dataset.end) {
        endDate = new Date(event.currentTarget.dataset.end*1000)
        endInput.value = dateToDateTimeLocal(endDate)
    } else {
        endDate = dateTimeLocalToDate(endInput.value)
    }
    // set the selection
    setSelection(startDate, endDate)
    submitDateForm(startDate, endDate)
}

// Trace buttons:
function traceClickHandler(event) {
    const form = document.getElementById("search-form");
    if (!form) return;
    // dynamically create the form items from the effects data
    const keys = Object.keys(event.currentTarget.dataset);
    for (let i = 0; i < keys.length; i++) {
        let value = event.currentTarget.dataset[keys[i]]
        if (value.startsWith("[")) {
            //the key has multiple values
            //so we make multiple filters
            //yes, json.parse works to format "[a,b,c]" into an array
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

function addFilter(form, key, value) {
    //don't allow adding the same filter if it already exists obviously
    const duplicateInput = document.querySelector(`form input[name="q[trace_${key}_eq][]"][value="${value}"]`);
    if (duplicateInput) {
        return;
    }
    const input = document.createElement('input');
    input.type = 'hidden';
    //match the generated scope name in the ruby model
    input.name = `q[trace_${key}_eq][]`
    input.value = value
    input.addEventListener('change', (event) => {
        event.target.closest('form')?.requestSubmit();
    })
    input.classList.add("hidden-trace-input")
    form.appendChild(input)
}