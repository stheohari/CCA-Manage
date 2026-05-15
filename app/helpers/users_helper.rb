# frozen_string_literal: true

# Small helpers for the manage-users pages.
# Maps user_type values onto the right tab label in the manage_users
# UI so links land back on the correct tab after an update.
module UsersHelper
  # returns the correct tab for the manage users page link
  def get_tab_from_user_type(user_type)
    case user_type
    when UserType::ACADEMIC
      'academics'
    when UserType::STAFF
      'staff'
    when UserType::NONE
      'unset'
    end
  end

  # descriptions of each user_type for the create users tab
  def get_user_type_desc(user_type)
    case user_type
    when UserType::ACADEMIC
      'Academics are members of CCAs. An academic will typically be a student, however academic leads are also classed as academics on CCAmanage.'
    when UserType::STAFF
      'Staff manage and oversee CCA activity. Staff roles include finance/safety staff, technicians, system administrators, and academic coordinators.'
    when UserType::NONE
      'Unset users can access the site, though they have no permissions and are only able to see a dashboard.'
    end
  end

  def get_radio_class(is_disabled_button)
    if is_disabled_button
      'card-label border rounded p-2 w-100 text-start opacity-50 bg-light pe-none'
    else
      'card-label border rounded p-2 w-100 text-start cursor-pointer'
    end
  end
end
