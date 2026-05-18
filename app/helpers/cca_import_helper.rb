# frozen_string_literal: true

# Bulk-import logic for the CCA xlsx upload.
# Reads a multi-sheet workbook with a known layout
# (CCA Overview, Budgets Roles, Members)
# and creates the CCA, its budget codes, any new
# team roles, and member access rows.
#
# Used by CcasController#import_ccas.
#
# @note Looks up members via Sheffield LDAP; rows for usernames
#   that are not in MUSE are skipped and reported back to the
#   uploader via NotificationService.
module CcaImportHelper
  def process_cca_xlsx_file(file)
    xlsx = Roo::Spreadsheet.open(file.path, extension: :xlsx)
    cca = process_cca_info(xlsx.sheet('CCA Overview'))
    if cca.nil?
      NotificationService.send_to(
        users: current_user,
        title: "Failed to import #{file.original_filename}.",
        message: 'Failed to create the CCA. Check that the spreadsheet has a CCA Overview sheet with title, description, and risk_assessment_url cells filled in.',
        priority: Priority::URGENT
      )
    else
      if xlsx.sheets.include?('Budgets')
        budget_successes, budget_failures = process_budget_info(xlsx.sheet('Budgets'), cca.id)
      else
        budget_successes = 0
        budget_failures = 0
      end
      process_team_role_info(xlsx.sheet('Roles'))
      user_successes, user_failures = process_members(xlsx.sheet('Members'), cca.id)

      NotificationService.send_to(
        users: current_user,
        title: "Successfully imported #{file.original_filename}",
        message: "Created CCA #{cca.title}, imported #{budget_successes} budgets and skipped #{budget_failures}, imported #{user_successes} users and skipped #{user_failures}.",
        priority: Priority::NOT_URGENT
      )
    end
  rescue StandardError => e
    NotificationService.send_to(
      users: current_user,
      title: "Failed to import #{file.original_filename}.",
      message: "Import error: #{e.message}",
      priority: Priority::URGENT
    )
  end

  private

  # Returns the CCA after creation
  def process_cca_info(sheet)
    cca = Cca.create(
      title: sheet.cell('A', 2),
      description: sheet.cell('B', 2),
      risk_assessment_url: sheet.cell('C', 2)
    )
    cca.persisted? ? cca : nil
  end

  # Returns nil
  def process_team_role_info(sheet)
    role_mapping = {
      'Project Lead'    => RoleTypeAcademic::PROJECT_LEAD,
      'Finance Officer' => RoleTypeAcademic::FINANCE_OFFICER,
      'Safety Officer'  => RoleTypeAcademic::SAFETY_OFFICER
    }.freeze

    sheet.each(
      role_title: 'Role Title',
      role_type: 'Role Type'
    ) do |row|
      # Sometimes it will pick up the header row, requiring a manual skip
      # Want to ensure that it ONLY does it on the header row, and not if
      # somebody's silly and puts "purpose" in the purpose field, for example.
      next if row[:role_title] == 'Role Title' && row[:role_type] == 'Role Type'

      # grabs the role type from the mapping seen above, defaults to custom if none of the above fit
      mapped_role_type = role_mapping.fetch(row[:role_type], RoleTypeAcademic::CUSTOM)

      # doesn't create doubles of the same role
      TeamRole.find_or_create_by!(
        role_name: row[:role_title].titleize,
        role_type: mapped_role_type
      )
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
      # Sometimes it will pick up the header row, requiring a manual skip
      # Want to ensure that it ONLY does it on the header row, and not if
      # somebody's silly and puts "purpose" in the purpose field, for example.
      if row[:cost_code] == 'Cost Code' && row[:budget_type_str] == 'Budget Type' &&
         row[:purpose] == 'Purpose' && row[:value] == 'Value'
        next
      end

      Budget.create_budget(
        row[:cost_code],
        BudgetType.from_humanised(row[:budget_type_str]),
        cca_id,
        row[:value],
        current_user.id, row[:purpose]
      )
      successes += 1
    rescue ArgumentError

      failures += 1
    end
    [successes, failures]
  end

  # Returns a tuple of the number of successes and failures
  def process_members(sheet, cca_id)
    successes = 0
    failures = 0
    sheet.each(email: 'Member Email', role: 'Role') do |row|
      # Sometimes it will pick up the header row, requiring a manual skip
      # Want to ensure that it ONLY does it on the header row, and not if
      # somebody's silly and puts "purpose" in the purpose field, for example.
      next if row[:email] == 'Member Email' && row[:role] == 'Role'

      # Skip any users' accounts that don't exist in MUSE
      unless User.ldap_user_exists?(row[:email])
        failures += 1
        next
      end

      # CCA importing isn't intended to allow importing MEE staff members, as
      # they shouldn't be assigned to an individual module
      imported_user = User.create_new_user_from_ldap(row[:email], UserType::ACADEMIC)

      if imported_user.nil?
        failures += 1
        next
      else
        imported_user.save
      end

      # Assigning user to the CCA
      role = TeamRole.where(role_name: row[:role].titleize).first
      team_role_id = role&.id || student_team_role.id
      AcademicAccess.create!(
        user_id: imported_user.id,
        cca_id: cca_id,
        team_role_id: team_role_id,
        assigned_by_id: current_user.id
      )
      successes += 1
    end
    [successes, failures]
  end

  def student_team_role
    TeamRole.find_or_create_by!(
      role_name: 'Student', role_type: RoleTypeAcademic::STUDENT
    )
  end
end
