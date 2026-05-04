# frozen_string_literal: true

# Getting the first user account
Rails.application.config.after_initialize do
  if Rails.env.test?
    Rails.logger.info('In test environment, skipping initial user creation.')
  elsif User.none?
    # Ensuring there's not something set up already
    Rails.logger.info('User table is empty, creating first account.')

    env_file_path = "#{Rails.env}.env"
    # uid = File.readlines(env_file_path, chomp: true).strip

    uids = File.readlines(env_file_path, chomp: true).map

    # We only want the first user account to be loaded, but having the
    # code in place to allow for multiple to be set up is useful.
    uid = uids.first

    # Checking that there's at least one valid user account given
    if uid.blank? || !User.ldap_user_exists?(uid)
      raise(OptionParser::InvalidArgument, "#{Rails.env} Invalid user ID provided!")
    end

    # Create the account, and check it's been created properly
    user = User.create_new_user_from_ldap(uid, UserType::STAFF)
    if user.nil?
      raise(
        OptionParser::InvalidArgument,
        'Failed to create first user, invalid user ID provided!'
      )
    end

    # I don't know if this is the right role for supermax admin, but it's
    # inconsistently named everywhere in our documentation, so I'm not
    # really sure any more.
    StaffAccess.create!(
      user_id: user.id, role: RoleMee::ADMIN_TEAM, assigned_by_id: user.id
    )
  else
    Rails.logger.info(
      "User table isn't empty, skipping first account creation."
    )
  end
end
