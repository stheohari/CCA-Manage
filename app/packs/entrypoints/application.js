import Rails from "@rails/ujs";
import "@hotwired/turbo-rails";
import "@popperjs/core";
import "bootstrap";

// layout / partials
import '../scripts/hamburger_menu';
import '../scripts/dismiss_alerts';
import '../scripts/a11y_focus_and_announce';
import '../scripts/enable_tooltips';

// filters
import '../scripts/filters/load_header_squash_filters';
import '../scripts/filters/live_search_and_persist_on_sort';
import '../scripts/filters/search_select_filters';
import '../scripts/filters/live_range';
import '../scripts/filters/reset_filters';
import '../scripts/filters/stop_override';
import '../scripts/filters/force_uncheck_boolean';
import '../scripts/filters/remove_filter_by_badge';

// other
import '../scripts/manage_modals';
import '../scripts/upload_handler';
import '../scripts/persist_pagy_limit';
import "chartkick/chart.js";
import '../scripts/turbo_confirm';

// page-specific scripts
import '../scripts/purchase-form';
import '../scripts/manage_roles';

Rails.start();
