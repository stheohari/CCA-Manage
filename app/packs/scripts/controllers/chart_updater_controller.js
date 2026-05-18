import { Controller } from "@hotwired/stimulus"
import SelectDragPlugin from "@01coder/chartjs-plugin-selectdrag";
import {submitDateForm, dateToDateTimeLocal, dateTimeLocalToDate} from "../audit_utils";

export default class extends Controller {
    static values = { data: Array, dateBounds: Array }

    connect() {
        const chart = Chartkick.charts["interactive-timeline"]
        if (chart) {
            const parsedDataValue = this.dataValue.map((values) => [new Date(values[0]), values[1]])

            // const old = chart.data[0].data.map((values) => [dateTimeLocalToDate(values[0]), values[1]])
            const old = chart.data[0].data
            //diff them
            if (this.arraysIdentical(old, parsedDataValue)) {
                return;
            }
            //if we are actually going to set new data, clear the selection before otherwise
            //the plugin cries about it
            SelectDragPlugin.clearSelection(chart.getChartObject())
            //reset the actual filter params to the original value to prevent a desync
            submitDateForm(new Date(this.dateBoundsValue[0]), new Date(this.dateBoundsValue[1]))
            chart.updateData(parsedDataValue)

        }
    }
    //diff 2 arrays where order does not matter
    arraysIdentical(arr1, arr2) {
        if (arr1.length !== arr2.length) return false;
        const frequencyMap = new Map();
        for (const [timestamp, val] of arr1) {
            const key = `${timestamp.getTime()}_${val}`;
            frequencyMap.set(key, (frequencyMap.get(key) || 0) + 1);
        }
        for (const [timestamp, val] of arr2) {
            const key = `${timestamp.getTime()}_${val}`;
            const count = frequencyMap.get(key);
            if (!count) return false;
            frequencyMap.set(key, count - 1);
        }
        return true;
    }
}