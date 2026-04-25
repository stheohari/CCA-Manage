# frozen_string_literal: true

# a
module CcaImportHelper
  def process_file(filename)
    xlsx = Roo::Spreadsheet.open(filename)
    cca = process_cca_info(xlsx.sheet('CCA Overview'))
    process_budget_info(xlsx.sheet('Budgets'), cca.id)
    process_members(xlsx.sheet('Members'))
  end

  private

  # Returns the CCA after creation
  def process_cca_info(sheet)
    sheet.each(
      title: 'CCA Title',
      description: 'Description',
      risk_ass_url: 'Risk Assessment URL',
      proj_lead_role_name: 'Project Lead Role Name',
      finance_role_name: 'Finance Officer Role Name',
      safety_role_name: 'Safety Officer Role Name'
    ) do |row|
      Cca.create(
        title: row[:title],
        description: row[:description],
        risk_assessment_url: row[:risk_ass_url]
      )

      # TODO: figure out how to create the custom role names
    end
  end

  # Returns nil
  def process_budget_info(sheet, cca_id)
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
    end
  end

  # Returns nil
  def process_members(sheet)
    sheet.each(email: 'Email', role: 'Role') do |row|
      User.ldap_user_exists?(row[:email])

      # We shouldn't ever need to import staff members, hence hard-coding user
      # type
      imported_user = User.create_new_user_from_ldap(identifier, UserType::ACADEMIC)
      # TODO: assign user to CCA
    end
  end
end