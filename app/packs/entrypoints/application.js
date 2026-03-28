import Rails from "@rails/ujs";
import "@hotwired/turbo-rails";
import "bootstrap";

// layout / partials
import '../scripts/hamburger_menu';

// filters
import '../scripts/filters/load_header_squash_filters';
import '../scripts/filters/live_search_and_persist_on_sort';
import '../scripts/filters/search_select_filters';
import '../scripts/filters/live_range';
import '../scripts/filters/reset_filters';
import '../scripts/filters/stop_override';
import '../scripts/filters/force_uncheck_boolean';
import '../scripts/filters/remove_filter_by_badge';
import '../scripts/load_header_squash_filters';
import '../scripts/purchase-form';

// other
import '../scripts/manage_modals';
import '../scripts/upload_handler';

Rails.start();