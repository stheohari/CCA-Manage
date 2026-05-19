import {Controller} from "@hotwired/stimulus"
import {jsonDataToChartFormat, jsonDataToNativeChartFormat, setChartByDateInput} from "../audit_utils";
import SelectDragPlugin from "@01coder/chartjs-plugin-selectdrag";

export default class extends Controller {
    static values = {
        data: Array, dateBounds: Array,
        selectionActive: {type: Boolean, default: false}
    }

    connect() {


        const chart = Chartkick.charts["interactive-timeline"]
        if (!chart) return


        const parsedDataValue = jsonDataToChartFormat(this.dataValue)

        const old = chart.data[0].data
        //diff them
        if (this.arraysIdentical(old, parsedDataValue)) {
            return;
        }

        chart.getChartObject().data.datasets[0].data = jsonDataToNativeChartFormat(this.dataValue);
        chart.getChartObject().update();
        if (this.selectionActiveValue) {
            setChartByDateInput()
        }
        //otherwise let it disappear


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
    handleSelectionComplete(event) {
        this.selectionActiveValue = true;
    }
}