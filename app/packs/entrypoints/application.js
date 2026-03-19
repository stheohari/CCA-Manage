import Rails from "@rails/ujs";
import "@hotwired/turbo-rails";
import "bootstrap/dist/js/bootstrap.bundle"
import '../scripts/hamburger_menu';
import '../scripts/load_header_squash_filters';
import '../scripts/filters/live_search_and_persist_on_sort';
import '../scripts/filters/search_select_filters';
import '../scripts/filters/live_range';
import '../scripts/filters/reset_filters';

Rails.start();