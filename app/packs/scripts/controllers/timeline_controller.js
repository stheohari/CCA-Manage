import {Controller} from "@hotwired/stimulus"
import {Chart} from "chart.js";
import SelectDragPlugin from "@01coder/chartjs-plugin-selectdrag";
import {
    submitDateForm,
    dateToDateTimeLocal,
    dateTimeLocalToDate,
    jsonDataToChartFormat,
    setSelection
} from "../audit_utils";

Chart.register(SelectDragPlugin)
Chartkick.config.autoDestroy = false;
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
    const customEvent = new CustomEvent("timeline-selection-complete");
    // set inputs when the values change
    document.getElementById("audit-start-date-input").value = dateToDateTimeLocal(startDate)
    document.getElementById("audit-end-date-input").value = dateToDateTimeLocal(endDate)
    submitDateForm(startDate, endDate)
    window.dispatchEvent(customEvent)
};


// The actual controller

export default class extends Controller {
    static values = {data: Object, chartData: Array, dateBounds: Array, dateUnit: String}
    static outlets = ["chart-updater"]
    chart = null

    // The chart has to be programmatically created due to various turbo race conditions
    connect() {
        this.chart = new Chartkick.LineChart("interactive-timeline", jsonDataToChartFormat(this.chartDataValue), {
            height: "100%",
            dataset: {type: "bar"},
            library: {
                borderSkipped: true,
                plugins: {
                    selectdrag: {
                        colors: {
                            selection: "#e8eff6",
                            selected: "#440099",
                            unselected: "#cccccc"
                        },
                        enabled: true, output: "value", highlight: true
                    }
                },
                scales: {
                    x: {
                        min: new Date(this.dateBoundsValue[0]), max: new Date(this.dateBoundsValue[1]),
                        type: "time", time: {stepSize: 1, unit: this.dateUnitValue},
                        ticks: {
                            source: "auto", autoSkip: true,
                            maxRotation: 0, minRotation: 0, autoSkipPadding: 7
                        }
                    },
                    y: {ticks: {display: false}, grace: "2%"}
                },
            }
        })
    }

    disconnect() {
        this.chart.destroy()
    }

    dateInputEvent(event) {
        let startString = document.getElementById("audit-start-date-input").value
        let endString = document.getElementById("audit-end-date-input").value
        let startDate = dateTimeLocalToDate(startString)
        let endDate = dateTimeLocalToDate(endString)

        if (startDate >= endDate) return;

        submitDateForm(startDate, endDate)
        setSelection(startDate, endDate)
    }

    presetClickHandler(event) {
        const startInput = document.getElementById("audit-start-date-input")
        const endInput = document.getElementById("audit-end-date-input")
        const dataset = event.currentTarget.dataset

        if (!dataset.start && !dataset.end) {
            this.clearSelection();
            startInput.value = dataset.initialStart
            endInput.value = dataset.initialEnd
            // explicitly disable the the active selection tracking boolean
            if (this.hasChartUpdaterOutlet) {
                this.chartUpdaterOutlet.selectionActiveValue = false;
            }
            submitDateForm(dateTimeLocalToDate(dataset.initialStart), dateTimeLocalToDate(dataset.initialEnd))
            return;
        }

        let startDate = new Date()
        let endDate = new Date()

        if (dataset.start) {
            startDate = new Date(dataset.start * 1000)
            startInput.value = dateToDateTimeLocal(startDate)
        } else {
            startDate = dateTimeLocalToDate(startInput.value)
        }

        if (dataset.end) {
            endDate = new Date(dataset.end * 1000)
            endInput.value = dateToDateTimeLocal(endDate)
        } else {
            endDate = dateTimeLocalToDate(endInput.value)
        }

        setSelection(startDate, endDate)
        submitDateForm(startDate, endDate)
    }


    clearSelection() {
        const chart = Chartkick.charts["interactive-timeline"]?.getChartObject()
        if (chart) SelectDragPlugin.clearSelection(chart)
    }
}