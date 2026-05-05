# frozen_string_literal: true

# Getting the first user account
Rails.application.config.after_initialize do
  if Rails.env.test?
    Rails.logger.info('In test environment, skipping initial user creation.')
  elsif User.none?
    # Ensuring there's not something set up already
    Rails.logger.info('User table is empty, creating first account.')

    env_file_path = "#{Rails.env}.env"
    unless File.exist?(env_file_path)
      raise(
        OptionParser::InvalidArgument,
        'Failed to create first user, no ENV file provided!'
      )
    end

    uids = File.readlines(env_file_path, chomp: true)

    raise(OptionParser::InvalidArgument, 'No user IDs found in ENV file!') if array_is_empty?(uids)

    uids.each do |uid|
      next if uid.blank?
      # Checking that there's at least one valid user account given
      unless User.ldap_user_exists?(uid)
        raise(OptionParser::InvalidArgument, 'User ID could not be found on MUSE!')
      end

      # Create the account, and check it's been created properly
      user = User.create_new_user_from_ldap(uid, UserType::STAFF)
      if user.nil?
        raise(
          OptionParser::InvalidArgument,
          'Failed to create first user, invalid user ID provided!'
        )
      end

      # This sets a user to have the max levels of permissions
      StaffAccess.create!(
        user_id: user.id, role: RoleMee::ADMIN_TEAM, assigned_by_id: user.id
      )
    end
  else
    Rails.logger.info(
      "User table isn't empty, skipping first account creation."
    )
  end
end

# A helper method to show when an array is full of empty items
def array_is_empty?(array)
  count = 0
  array.each do |item|
    count += 1 if item.empty?
  end
  array.count == count
end