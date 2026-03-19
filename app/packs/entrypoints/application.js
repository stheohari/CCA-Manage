import Rails from "@rails/ujs";
import "@hotwired/turbo-rails";
import "bootstrap/dist/js/bootstrap.bundle"
import '../scripts/hamburger_menu';
import '../scripts/load_header_squash_filters';
import '../scripts/live_search';
import '../scripts/live_search_suppliers';
import 'select2-bootstrap-theme/dist/select2-bootstrap.css';

import $ from 'jquery';

window.$ = window.jquery = $;

$(document).on('turbolinks:load', function() {
    $('.select2-dropdown').select2({
        minimumResultsForSearch: 0,
        width: '100%'
    });
});

Rails.start();