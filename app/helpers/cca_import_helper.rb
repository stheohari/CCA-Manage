# frozen_string_literal: true

# a
module CcaImportHelper
  def process_cca_xlsx_file(file)
    xlsx = Roo::Spreadsheet.open(file.path, extension: :xlsx)
    cca = process_cca_info(xlsx.sheet('CCA Overview'))
    if cca.nil?
      NotificationService.send_to(
        current_user, "Failed to import #{file.original_filename}.", Priority::URGENT
      )
    else
      budget_successes, budget_failures = process_budget_info(xlsx.sheet('Budgets'), cca.id)
      process_team_role_info(xlsx.sheet('Roles'))
      user_successes, user_failures = process_members(xlsx.sheet('Members'), cca.id)

      NotificationService.send_to(
        current_user,
        "Successfully imported #{file.original_filename} - Created CCA #{cca.description},
imported #{budget_successes} budgets and skipped #{budget_failures}, imported #{user_successes}
users and skipped #{user_failures}.", Priority::NOT_URGENT
      )
    end
  end
  handle_asynchronously :process_cca_xlsx_file

  private

  # Returns the CCA after creation
  def process_cca_info(sheet)
    sheet.each(
      title: 'CCA Title',
      description: 'Description',
      risk_ass_url: 'Risk Assessment URL',
    ) do |row|
      Cca.create(
        title: row[:title],
        description: row[:description],
        risk_assessment_url: row[:risk_ass_url]
      )
      # Needed because .create doesn't throw an exception if it can't save the
      # CCA, but it'll still return it. We don't want to use .create! so that we
      # can handle it gracefully in the method, but also so that it returns the
      # created item.
      # Cca.where(title: row[:title])
    end
  end

  # Returns nil
  def process_team_role_info(sheet)
    sheet.each(
      role_title: 'Role Title',
      role_type: 'Role Type'
    ) do |row|
      case row[:role_type]
      when row[:role_type] == 'Project Lead'
        TeamRole.create!(role_name: row[:role_title], role_type: RoleTypeAcademic::PROJECT_LEAD)
      when row[:role_type] == 'Finance Officer'
        TeamRole.create!(role_name: row[:role_title], role_type: RoleTypeAcademic::FINANCE_OFFICER)
      when row[:role_type] == 'Safety Officer'
        TeamRole.create!(role_name: row[:role_title], role_type: RoleTypeAcademic::SAFETY_OFFICER)
      else
        TeamRole.create!(role_name: row[:role_title], role_type: RoleTypeAcademic::CUSTOM)
      end
    end
  end

  # Returns the number of successful and failed imports
  # I don't really know how
  def process_budget_info(sheet, cca_id)
    successes = 0
    failures = 0
    sheet.each(
      cost_code: 'Cost Code',
      budget_type_str: 'Budget Type',
      purpose: 'Purpose',
      value: 'Value'
    ) do |row|
      Budget.create_budget(
        cost_code: row[:cost_code],
        budget_type: row[:budget_type],
        cca_id: cca_id,
        initial_budget_amount: row[:value],
        created_by_id: current_user.id,
        purpose: row[:purpose]
      )
      successes += 1
    end
    [successes, failures]
  end

  # Returns a tuple of the number of successes and failures
  def process_members(sheet, cca_id)
    successes = 0
    failures = 0
    sheet.each(email: 'Email', role: 'Role') do |row|
      User.ldap_user_exists?(row[:email])

      # CCA importing isn't intended to allow importing MEE staff members, as
      # they shouldn't be assigned to an individual module
      imported_user = User.create_new_user_from_ldap(identifier, UserType::ACADEMIC)

      if imported_user.nil?
        failures += 1
        next
      end

      role = TeamRole.where(role_name: row[:role]).first
      # TODO: add a way to say that a user hasn't been added because their role wasn't found
      if role.nil?
        failures += 1
        next
      end

      users_team_role = role.id

      # Assigning user to the CCA
      AcademicAccess.create!(
        user_id: imported_user.id,
        cca_id: cca_id,
        team_role_id: users_team_role.id,
        assigned_by_id: current_user.id,
      )
      successes += 1
    end
    [successes, failures]
  end
end
