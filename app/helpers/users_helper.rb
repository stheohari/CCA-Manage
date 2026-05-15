# frozen_string_literal: true

# View layer helpers for the manage users pages.
# Tab routing for user types and the description copy styling used on 
# the create-user form.
module UsersHelper
  # Maps a user_type value to the corresponding tab name on the manage
  # users page (so links opening a user related page land on the right
  # tab).
  #
  # @param user_type [String] one of `UserType::ACADEMIC`/
  #   `UserType::STAFF`/`UserType::NONE`
  # @return [String, nil] tab key (`"academics"`/`"staff"`/
  #   `"unset"`), or nil if the user_type isn't recognised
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

  # Returns the descriptive copy shown next to each user type
  # button on the create user form, explaining what each type can do.
  #
  # @param user_type [String] one of `UserType::ACADEMIC`/
  #   `UserType::STAFF`/`UserType::NONE`
  # @return [String, nil] the descriptive sentence for that user type,
  #   or nil if the user_type is not recognised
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

  # Returns the CSS class for a label. 
  # Disabled get a grey, non-interactive style; 
  # enabled get the cursor pointer.
  #
  # @param is_disabled_button [Boolean] true if the button should appear
  #   disabled
  # @return [String] the appropriate Bootstrap CSS class string
  def get_radio_class(is_disabled_button)
    if is_disabled_button
      'card-label border rounded p-2 w-100 text-start opacity-50 bg-light pe-none'
    else
      'card-label border rounded p-2 w-100 text-start cursor-pointer'
    end
  end
end
