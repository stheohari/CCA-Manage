# frozen_string_literal: true

# === CCAManage Demo Seed ===
#
# Default behaviour: idempotent. Re-running adds anything missing without
# duplicating. Safe to run repeatedly while iterating.
#
# `DEMO_RESET=1 bin/rails db:seed` wipes all domain data and rebuilds from
# scratch.

# ============================================================================
# Section 0: Optional destructive reset (gated)
# ============================================================================

if ENV['DEMO_RESET'] == '1'
  puts '[reset] DEMO_RESET=1 detected, wiping domain data...'
  ItemLog.delete_all
  UserNotification.delete_all
  ItemCategory.delete_all
  AssignedTraining.delete_all
  AcademicAccess.delete_all
  # Break the Purchase <-> ApprovalStep FK cycle before bulk deletes.
  Purchase.unscoped.update_all(approval_step_id: nil)
  ApprovalStep.delete_all
  StaffAccess.delete_all
  Item.delete_all
  PurchaseLog.delete_all
  Purchase.delete_all
  Budget.update_all(budget_data_id: nil)
  BudgetDatum.delete_all
  Budget.delete_all
  Cca.delete_all
  SupplierLog.delete_all
  Supplier.delete_all
  TrainingModule.delete_all
  Notification.delete_all
  TeamRole.delete_all
  User.delete_all
  puts '[reset] domain data wiped.'
end

ActiveRecord::Base.transaction do
  # ==========================================================================
  # Section 1: Real team users
  # ==========================================================================
  puts '[1/13] real team users...'

  james = User.find_or_create_by!(username: 'el1jss') do |u|
    u.first_name = 'James'; u.surname = 'Screaton'
    u.email = 'j.screaton@sheffield.ac.uk'; u.user_type = UserType::STAFF
  end
  conrad = User.find_or_create_by!(username: 'aca24cr') do |u|
    u.first_name = 'Conrad'; u.surname = 'Robinson'
    u.email = 'crobinson6@sheffield.ac.uk'; u.user_type = UserType::STAFF
  end
  saul = User.find_or_create_by!(username: 'ace23st') do |u|
    u.first_name = 'Saul'; u.surname = 'Theohari'
    u.email = 'stheohari@sheffield.ac.uk'; u.user_type = UserType::ACADEMIC
  end
  estella = User.find_or_create_by!(username: 'acb23ep') do |u|
    u.first_name = 'Estella'; u.surname = 'Perkons'
    u.email = 'eperkons1@sheffield.ac.uk'; u.user_type = UserType::STAFF
  end
  anna = User.find_or_create_by!(username: 'acd24ap') do |u|
    u.first_name = 'Anna'; u.surname = 'Pakhaliuk'
    u.email = 'apakhaliuk1@sheffield.ac.uk'; u.user_type = UserType::ACADEMIC
  end
  owen = User.find_or_create_by!(username: 'acb23ob') do |u|
    u.first_name = 'Owen'; u.surname = 'Brooks'
    u.email = 'obrooks1@sheffield.ac.uk'; u.user_type = UserType::STAFF
  end
  harry = User.find_or_create_by!(username: 'aca24hej') do |u|
    u.first_name = 'Harry'; u.surname = 'James'
    u.email = 'hejames2006@sheffield.ac.uk'; u.user_type = UserType::STAFF
  end

  # ==========================================================================
  # Section 2: Demo character users
  # ==========================================================================
  puts '[2/13] demo character users...'

  if (existing = User.find_by(username: 'oscar888', first_name: 'Oscar'))
    existing.update!(first_name: 'Alex')
  end

  steve = User.find_or_create_by!(username: 'steve222') do |u|
    u.first_name = 'Steve'; u.surname = 'Garcia'
    u.email = 'steve@example.com'; u.user_type = UserType::NONE
  end

  bob = User.find_or_create_by!(username: 'bob123') do |u|
    u.first_name = 'Bob'; u.surname = 'Johnson'
    u.email = 'bob@example.com'; u.user_type = UserType::STAFF
  end
  david = User.find_or_create_by!(username: 'david789') do |u|
    u.first_name = 'David'; u.surname = 'Wilson'
    u.email = 'david@example.com'; u.user_type = UserType::STAFF
  end
  frank = User.find_or_create_by!(username: 'frank654') do |u|
    u.first_name = 'Frank'; u.surname = 'Miller'
    u.email = 'frank@example.com'; u.user_type = UserType::STAFF
  end
  george = User.find_or_create_by!(username: 'george987') do |u|
    u.first_name = 'George'; u.surname = 'Garcia'
    u.email = 'george@example.com'; u.user_type = UserType::STAFF
  end
  isobel = User.find_or_create_by!(username: 'isobel222') do |u|
    u.first_name = 'Isobel'; u.surname = 'Philpott'
    u.email = 'isobel@example.com'; u.user_type = UserType::STAFF
  end
  jordan = User.find_or_create_by!(username: 'jordan284') do |u|
    u.first_name = 'Jordan'; u.surname = 'Kalman'
    u.email = 'jordan@example.com'; u.user_type = UserType::STAFF
  end

  alice = User.find_or_create_by!(username: 'alice128') do |u|
    u.first_name = 'Alice'; u.surname = 'Smith'
    u.email = 'alice@example.com'; u.user_type = UserType::ACADEMIC
  end
  charlie = User.find_or_create_by!(username: 'charlie456') do |u|
    u.first_name = 'Charlie'; u.surname = 'Brown'
    u.email = 'charlie@example.com'; u.user_type = UserType::ACADEMIC
  end
  eve = User.find_or_create_by!(username: 'eve321') do |u|
    u.first_name = 'Eve'; u.surname = 'Davis'
    u.email = 'eve@example.com'; u.user_type = UserType::ACADEMIC
  end
  jacob = User.find_or_create_by!(username: 'jacob333') do |u|
    u.first_name = 'Jacob'; u.surname = 'Anderson'
    u.email = 'jacob@example.com'; u.user_type = UserType::ACADEMIC
  end
  kate = User.find_or_create_by!(username: 'kate444') do |u|
    u.first_name = 'Kate'; u.surname = 'Thomas'
    u.email = 'kate@example.com'; u.user_type = UserType::ACADEMIC
  end
  lisa = User.find_or_create_by!(username: 'lisa555') do |u|
    u.first_name = 'Lisa'; u.surname = 'Taylor'
    u.email = 'lisa@example.com'; u.user_type = UserType::ACADEMIC
  end
  michael = User.find_or_create_by!(username: 'michael666') do |u|
    u.first_name = 'Michael'; u.surname = 'Moore'
    u.email = 'michael@example.com'; u.user_type = UserType::ACADEMIC
  end
  nancy = User.find_or_create_by!(username: 'nancy777') do |u|
    u.first_name = 'Nancy'; u.surname = 'Jackson'
    u.email = 'nancy@example.com'; u.user_type = UserType::ACADEMIC
  end
  alex = User.find_or_create_by!(username: 'oscar888') do |u|
    u.first_name = 'Alex'; u.surname = 'White'
    u.email = 'alex@example.com'; u.user_type = UserType::ACADEMIC
  end
  paul = User.find_or_create_by!(username: 'paul999') do |u|
    u.first_name = 'Paul'; u.surname = 'Harris'
    u.email = 'paul@example.com'; u.user_type = UserType::ACADEMIC
  end
  quincy = User.find_or_create_by!(username: 'quincy000') do |u|
    u.first_name = 'Quincy'; u.surname = 'Martin'
    u.email = 'quincy@example.com'; u.user_type = UserType::ACADEMIC
  end
  rachel = User.find_or_create_by!(username: 'rachel111') do |u|
    u.first_name = 'Rachel'; u.surname = 'Thompson'
    u.email = 'rachel@example.com'; u.user_type = UserType::ACADEMIC
  end

  # New: Mia (filler member of Sheffield Robotics), Tom (PCB purchase requestor)
  mia = User.find_or_create_by!(username: 'mia222') do |u|
    u.first_name = 'Mia'; u.surname = 'Patel'
    u.email = 'mpatel3@sheffield.ac.uk'; u.user_type = UserType::ACADEMIC
  end
  tom = User.find_or_create_by!(username: 'tom333') do |u|
    u.first_name = 'Tom'; u.surname = 'Reilly'
    u.email = 'treilly1@sheffield.ac.uk'; u.user_type = UserType::ACADEMIC
  end

  # ==========================================================================
  # Section 3: Staff access
  # ==========================================================================
  puts '[3/13] staff access...'

  staff_assignments = [
    [george.id,  RoleMee::FINANCE_COORDINATOR],
    [bob.id,     RoleMee::FINANCE_TEAM],
    [harry.id,   RoleMee::SAFETY_COORDINATOR],
    [frank.id,   RoleMee::SAFETY_TEAM],
    [david.id,   RoleMee::ADMIN_TEAM],
    [isobel.id,  RoleMee::READ_ONLY_REVIEWER],
    [jordan.id,  RoleMee::CCA_TECHNICIAN],
    [anna.id,    RoleMee::SAFETY_COORDINATOR],
    [estella.id, RoleMee::ADMIN_TEAM],
    [james.id,   RoleMee::FINANCE_TEAM],
    [conrad.id,  RoleMee::FINANCE_TEAM],
    [saul.id,    RoleMee::FINANCE_COORDINATOR],
    [owen.id,    RoleMee::READ_ONLY_REVIEWER]
  ]
  staff_assignments.each do |user_id, role|
    StaffAccess.find_or_create_by!(user_id: user_id, role: role) do |sa|
      sa.assigned_by_id = david.id
    end
  end

  # ==========================================================================
  # Section 4: Training modules
  # ==========================================================================
  puts '[4/13] training modules...'

  health_safety = TrainingModule.find_or_create_by!(title: 'Health and Safety') do |t|
    t.description = 'Mandatory health and safety training for all staff and students.'
    t.training_type = TrainingType::SAFETY
  end
  finance = TrainingModule.find_or_create_by!(title: 'Finance') do |t|
    t.description = 'Required for any student submitting purchase requests. Covers University procurement rules and budget code use.'
    t.training_type = TrainingType::FINANCE
  end
  driving = TrainingModule.find_or_create_by!(title: "Driver's License") do |t|
    t.description = 'Confirmation of valid licence for using University fleet vehicles.'
    t.training_type = TrainingType::CUSTOM
  end

  # ==========================================================================
  # Section 5: Assigned trainings (6 finance completions for the demo's
  # "historical module with 6 completions")
  # ==========================================================================
  puts '[5/13] assigned trainings...'

  finance_completed = [alex, saul, conrad, anna, eve, tom]
  finance_completed.each do |user|
    AssignedTraining.find_or_create_by!(user_id: user.id, training_id: finance.id) do |at|
      at.creator_id = david.id
      at.marker_id = david.id
      at.completed_at = Time.current
    end
  end

  # other completions
  AssignedTraining.find_or_create_by!(user_id: alice.id, training_id: health_safety.id) do |at|
    at.creator_id = david.id; at.marker_id = david.id; at.completed_at = Time.current
  end
  AssignedTraining.find_or_create_by!(user_id: paul.id, training_id: driving.id) do |at|
    at.creator_id = david.id; at.marker_id = david.id; at.completed_at = Time.current
  end

  # pending (not yet completed)
  [quincy, rachel].each do |user|
    AssignedTraining.find_or_create_by!(user_id: user.id, training_id: health_safety.id) do |at|
      at.creator_id = david.id
    end
  end

  # ==========================================================================
  # Section 6: CCAs
  # ==========================================================================
  puts '[6/13] CCAs...'

  # One-shot migrations: rename old CCAs if they exist. Safe to remove after
  # all environments have been migrated and the old names are no longer present.
  if (legacy = Cca.find_by(title: 'Computer Science'))
    legacy.update!(
      title: 'Sheffield Robotics Lab',
      description: 'Sheffield Robotics Lab brings together undergraduates designing and building autonomous platforms for research and competition.',
      risk_assessment_url: 'https://drive.google.com/file/d/SRL-RA-2026/view'
    )
  end
  if (legacy = Cca.find_by(title: 'Mathematics'))
    legacy.update!(
      title: 'Formula Student',
      description: 'Sheffield Formula Student designs, builds, and races a single-seater electric vehicle to FSUK competition standard.',
      risk_assessment_url: 'https://drive.google.com/file/d/FS-RA-2026/view'
    )
  end

  sheffield_robotics = Cca.find_or_create_by!(title: 'Sheffield Robotics Lab') do |c|
    c.description = 'Sheffield Robotics Lab brings together undergraduates designing and building autonomous platforms for research and competition.'
    c.risk_assessment_url = 'https://drive.google.com/file/d/SRL-RA-2026/view'
  end
  formula_student = Cca.find_or_create_by!(title: 'Formula Student') do |c|
    c.description = 'Sheffield Formula Student designs, builds, and races a single-seater electric vehicle to FSUK competition standard.'
    c.risk_assessment_url = 'https://drive.google.com/file/d/FS-RA-2026/view'
  end
  physics = Cca.find_or_create_by!(title: 'Physics') do |c|
    c.description = 'Department of Physics'
    c.risk_assessment_url = 'http://example.com/risk_assessment_physics.pdf'
  end

  # ==========================================================================
  # Section 7: Budgets
  # ==========================================================================
  puts '[7/13] budgets...'

  srl_cost_centre = Budget.find_by(cost_code: '604411') ||
                    Budget.create_budget('604411', BudgetType::COST_CENTRE, sheffield_robotics.id, 4000.0, david.id, 'Sheffield Robotics Lab cost-centre budget')
  srl_x_account   = Budget.find_by(cost_code: 'X/016634-12') ||
                    Budget.create_budget('X/016634-12', BudgetType::X_ACCOUNT, sheffield_robotics.id, 1500.0, david.id, 'Sheffield Robotics Lab X-account')

  fs_cost_centre  = Budget.find_by(cost_code: '604821') ||
                    Budget.create_budget('604821', BudgetType::COST_CENTRE, formula_student.id, 6000.0, david.id, 'Formula Student cost-centre budget')
  fs_x_account    = Budget.find_by(cost_code: 'X/016712-04') ||
                    Budget.create_budget('X/016712-04', BudgetType::X_ACCOUNT, formula_student.id, 900.0, david.id, 'Formula Student X-account')

  physics_budget  = Budget.find_by(cost_code: 'C003') ||
                    Budget.create_budget('C003', BudgetType::COST_CENTRE, physics.id, 1000.0, david.id, 'Physics budget')

  # legacy budget aliases used by older filler purchases
  comp_sci_budget     = Budget.find_by(cost_code: 'C001') || srl_cost_centre
  comp_sci_more_money = Budget.find_by(cost_code: 'X123') || srl_x_account

  # ==========================================================================
  # Section 8: Team roles
  # ==========================================================================
  puts '[8/13] team roles...'

  team_roles_data = [
    { role_name: 'Project Lead',    role_type: RoleTypeAcademic::PROJECT_LEAD },
    { role_name: 'Student',         role_type: RoleTypeAcademic::STUDENT },
    { role_name: 'Finance Officer', role_type: RoleTypeAcademic::FINANCE_OFFICER },
    { role_name: 'Academic Lead',   role_type: RoleTypeAcademic::ACADEMIC_LEAD },
    { role_name: 'Custom',          role_type: RoleTypeAcademic::CUSTOM },
    { role_name: 'Safety Officer',  role_type: RoleTypeAcademic::SAFETY_OFFICER }
  ]
  team_roles_data.each do |attrs|
    TeamRole.find_or_create_by!(role_name: attrs[:role_name], role_type: attrs[:role_type])
  end

  project_lead    = TeamRole.find_by!(role_name: 'Project Lead')
  student_role    = TeamRole.find_by!(role_name: 'Student')
  finance_officer = TeamRole.find_by!(role_name: 'Finance Officer')
  academic_lead   = TeamRole.find_by!(role_name: 'Academic Lead')
  custom_role     = TeamRole.find_by!(role_name: 'Custom')
  safety_officer  = TeamRole.find_by!(role_name: 'Safety Officer')

  # ==========================================================================
  # Section 9: Academic access (CCA membership)
  # ==========================================================================
  puts '[9/13] academic access...'

  cca_memberships = [
    # Sheffield Robotics Lab
    [alice,   sheffield_robotics, safety_officer],
    [charlie, sheffield_robotics, academic_lead],
    [alex,    sheffield_robotics, finance_officer],
    [lisa,    sheffield_robotics, student_role],
    [saul,    sheffield_robotics, custom_role],
    [anna,    sheffield_robotics, project_lead],
    [mia,     sheffield_robotics, student_role],
    [tom,     sheffield_robotics, student_role],
    # Formula Student
    [paul,   formula_student, safety_officer],
    [nancy,  formula_student, academic_lead],
    [kate,   formula_student, project_lead],
    [quincy, formula_student, finance_officer],
    # Physics
    [jacob,   physics, project_lead],
    [michael, physics, academic_lead],
    [eve,     physics, finance_officer],
    [rachel,  physics, safety_officer]
  ]
  cca_memberships.each do |user, cca, role|
    AcademicAccess.find_or_create_by!(user_id: user.id, cca_id: cca.id, team_role_id: role.id) do |aa|
      aa.assigned_by_id = david.id
    end
  end

  # ==========================================================================
  # Section 10: Suppliers
  # ==========================================================================
  puts '[10/13] suppliers...'

  suppliers_data = [
    ['TS001',    'Tech Supplies Inc.',     true,  nil],
    ['OE002',    'Office Essentials Ltd.', false, nil],
    ['LE003',    'Lab Equipment Co.',      true,  nil],
    # demo realistic vendors
    ['RS-100',   'RS Components',          true,  nil],
    ['FN-200',   'Farnell',                true,  nil],
    ['MO-300',   'Mouser Electronics',     true,  nil],
    ['DK-400',   'Digi-Key Electronics',   true,  nil],
    ['CPC-500',  'CPC Farnell',            true,  nil],
    ['RPD-600',  'Rapid Electronics',      true,  nil],
    ['NK-700',   'Newark / element14',     true,  nil],
    ['CC-800',   'Cool Components',        true,  nil],
    ['PIM-820',  'Pimoroni',               true,  nil],
    ['TEK-1000', 'Tektronix UK',           true,  'Minimum order £200 to qualify for free shipping.'],
    ['KS-1100',  'Keysight Technologies',  true,  nil],
    ['ALW-1200', 'Aluminium Warehouse',    true,  'Trusted but slow lead time, allow 14 days.'],
    ['MIS-1300', 'Misumi UK',              true,  nil],
    ['WTH-1500', 'Würth Elektronik',       true,  nil],
    ['FST-1600', 'Festo',                  true,  nil],
    ['SKF-1700', 'SKF UK',                 true,  nil],
    ['TR-1800',  'TR Fastenings',          true,  nil],
    ['OE2-2000', 'onelectronics.com',      false, nil],
    ['CRD-2100', 'Conrad Electronic',      false, nil],
    ['ALI-2300', 'AliExpress',             false, nil],
    ['3DP-2400', '3D Print Filament UK',   true,  nil],
    ['HK-2600',  'Hobbyking',              true,  nil],
    ['ADA-2700', 'Adafruit Industries',    true,  nil],
    ['SF-2800',  'SparkFun Electronics',   true,  nil],
    ['SDS-2900', 'Seeed Studio',           true,  nil],
    ['JLC-3000', 'JLCPCB',                 true,  nil],
    ['MPL-2500', 'Maplin',                 true,  nil]
  ]
  suppliers_data.each do |code, name, trusted, comment|
    Supplier.find_or_create_by!(supplier_code: code) do |s|
      s.supplier_name = name
      s.trusted = trusted
      s.comment = comment
    end
  end

  # aliases for filler purchases
  tech_supplier     = Supplier.find_by!(supplier_code: 'TS001')
  office_essentials = Supplier.find_by!(supplier_code: 'OE002')
  lab_equipment     = Supplier.find_by!(supplier_code: 'LE003')

  # storyline aliases
  rs_components = Supplier.find_by!(supplier_code: 'RS-100')
  jlcpcb        = Supplier.find_by!(supplier_code: 'JLC-3000')
  filament_uk   = Supplier.find_by!(supplier_code: '3DP-2400')
  tektronix     = Supplier.find_by!(supplier_code: 'TEK-1000')

  # bulk import the engineering_suppliers.csv as background search filler
  csv_path = 'engineering_suppliers.csv'
  if File.exist?(csv_path) && Supplier.count < 1000
    puts '[10/13] bulk-loading engineering_suppliers.csv...'
    start_time = Time.current

    # Code is taken from the csv_helper.rb file - using SmarterCSV
    # massively improves the processing speed
    items = Set.new
    File.open(csv_path, 'rb:bom|utf-8') do |f|
      SmarterCSV.process(f) do |chunk|
        chunk.each do |row|
          next if row[:supplier_code].nil? || row[:supplier_name].nil?

          # Duplicates within the same file protection
          next if items.include?(row[:supplier_code])

          row[:trusted] = false if row[:trusted].nil?
          items << {
            supplier_code: row[:supplier_code],
            supplier_name: row[:supplier_name],
            trusted: row[:trusted],
            created_at: Time.current,
            updated_at: Time.current
          }
        end
      end
    end
    Supplier.import items.to_a, validate: true, on_duplicate_key_update: {
      conflict_target: [:supplier_code], columns: [:supplier_name]
    }
    puts "[10/13] bulk-loaded #{items.size} suppliers from CSV in #{Time.current - start_time} seconds."
  end

  # ==========================================================================
  # Section 11: Storyline purchases
  # ==========================================================================
  puts '[11/13] storyline purchases...'

  # ---- pcb: bounced back at safety with more-info comment ----
  unless Purchase.exists?(brief_description: 'PCB stack for autonomous platform power distribution board')
    puts '  [pcb] bounced back at safety...'
    pcb = Purchase.create!(
      requestor: alex,
      cca: sheffield_robotics,
      supplier: jlcpcb,
      budget: srl_cost_centre,
      brief_description: 'PCB stack for autonomous platform power distribution board',
      purpose: 'Two-layer power-distribution PCB plus matching ribbon cable and lead-free solder paste for the autonomous platform mainboard.',
      risk_assessment_url: 'https://drive.google.com/file/d/SRL-pcb-RA/view'
    )
    Item.create!(purchase: pcb, description: 'JLCPCB 2-layer FR-4 PCB, 100x80mm', product_code: 'JLC-PCB-2L', product_url: 'https://jlcpcb.com', quantity: 5, unit_cost: 14.50, vat_included: false, is_original_purchase: true
    ).tap do |item|
      item.item_categories.create!(category: Category::ELECTRICAL, log_creator_id: alex.id, is_original_purchase: true)
      item.item_categories.create!(category: Category::CIRCUITS,   log_creator_id: alex.id, is_original_purchase: true)
    end
    Item.create!(purchase: pcb, description: '20-way ribbon cable, 1m, 28AWG', product_code: 'RIB-20-1M', product_url: 'https://jlcpcb.com/ribbon', quantity: 2, unit_cost: 6.20, vat_included: false, is_original_purchase: true
    ).tap do |item|
      item.item_categories.create!(category: Category::WIRING, log_creator_id: alex.id, is_original_purchase: true)
    end
    Item.create!(purchase: pcb, description: 'Sn99.3/Cu0.7 lead-free solder paste, 250g jar', product_code: 'PASTE-250', product_url: 'https://jlcpcb.com/solder-paste', quantity: 1, unit_cost: 38.00, vat_included: false, is_original_purchase: true
    ).tap do |item|
      item.item_categories.create!(category: Category::MATERIAL, log_creator_id: alex.id, is_original_purchase: true)
      item.item_categories.create!(category: Category::CHEMICAL, log_creator_id: alex.id, is_original_purchase: true)
    end
    pcb.submit!(user: alex)
    pcb.transition_to!(
      next_stage: Stage::MEE_SAFETY_REVIEW,
      reviewer: frank,
      action: ReviewerAction::REQUEST_MORE_INFO,
      comment: 'Could you confirm the PCB substrate is FR-4 and not the flammable variant? I need a datasheet link before I can sign off, particularly given how close this gets to the lithium battery on item 2.'
    )
  end

  # ---- filament: approved through to ORDER_APPROVED, ready for Jordan ----
  unless Purchase.exists?(brief_description: 'PLA filament restock for Physics 3D printers')
    puts '  [filament] approved through to order...'
    fil = Purchase.create!(
      requestor: eve,
      cca: physics,
      supplier: filament_uk,
      budget: physics_budget,
      brief_description: 'PLA filament restock for Physics 3D printers',
      purpose: 'Used for academic demonstrations and undergraduate teaching aids printed at the Hicks 3D printer bay.',
      risk_assessment_url: 'https://drive.google.com/file/d/PHY-fil-RA/view'
    )
    Item.create!(purchase: fil, description: 'PLA filament, 1.75mm, red, 1kg spool', product_code: '3DP-RED-175', product_url: 'https://3dprintfilamentuk.com/red', quantity: 5, unit_cost: 18.50, vat_included: false, is_original_purchase: true
    ).tap do |item|
      item.item_categories.create!(category: Category::MATERIAL, log_creator_id: eve.id, is_original_purchase: true)
    end
    Item.create!(purchase: fil, description: 'PLA filament, 1.75mm, grey, 1kg spool', product_code: '3DP-GRY-175', product_url: 'https://3dprintfilamentuk.com/grey', quantity: 5, unit_cost: 18.50, vat_included: false, is_original_purchase: true
    ).tap do |item|
      item.item_categories.create!(category: Category::MATERIAL, log_creator_id: eve.id, is_original_purchase: true)
    end
    fil.submit!(user: eve)
    fil.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: frank, action: ReviewerAction::APPROVE, comment: 'Standard PLA, low risk. Approving.')
    fil.transition_to!(next_stage: Stage::ORDER_APPROVED, reviewer: bob, action: ReviewerAction::APPROVE, comment: 'Within budget, supplier on the trusted list. Approving.')
  end

  # ---- engine: full audit trail spanning weeks, ends ORDER_PLACED ----
  unless Purchase.exists?(brief_description: 'Engine assembly for Sheffield Robotics dyno test rig')
    puts '  [engine] full audit trail...'
    eng = Purchase.create!(
      requestor: alex,
      cca: sheffield_robotics,
      supplier: rs_components,
      budget: srl_x_account,  # initially wrong budget, gets corrected
      brief_description: 'Engine assembly for Sheffield Robotics dyno test rig',
      purpose: 'Make car go vroom',  # initially bad, gets corrected
      risk_assessment_url: 'https://drive.google.com/file/d/SRL-engine-RA/view'
    )
    Item.create!(purchase: eng, description: 'Exhaust manifold, mild steel, 4-2-1 layout', product_code: 'RS-EXH-4221', product_url: 'https://uk.rs-online.com/exh', quantity: 1, unit_cost: 800.00, vat_included: false, is_original_purchase: true
    ).tap do |item|
      item.item_categories.create!(category: Category::MECHANICAL, log_creator_id: alex.id, is_original_purchase: true)
    end
    Item.create!(purchase: eng, description: '12V starter battery, 60Ah AGM', product_code: 'RS-BAT-60AH', product_url: 'https://uk.rs-online.com/battery', quantity: 1, unit_cost: 150.00, vat_included: false, is_original_purchase: true
    ).tap do |item|
      item.item_categories.create!(category: Category::ELECTRICAL, log_creator_id: alex.id, is_original_purchase: true)
      item.item_categories.create!(category: Category::CHEMICAL,   log_creator_id: alex.id, is_original_purchase: true)
    end
    Item.create!(purchase: eng, description: 'Stainless steel intake valve', product_code: 'RS-VAL-SS', product_url: 'https://uk.rs-online.com/valve', quantity: 4, unit_cost: 50.00, vat_included: false, is_original_purchase: true
    ).tap do |item|
      item.item_categories.create!(category: Category::MECHANICAL, log_creator_id: alex.id, is_original_purchase: true)
    end

    submitted_at = Time.zone.local(2026, 3, 5, 10, 12)
    eng.submit!(user: alex)
    eng.update_columns(created_at: submitted_at, updated_at: submitted_at)
    eng.approval_steps.update_all(created_at: submitted_at, updated_at: submitted_at)

    # 2026-03-09: Frank request_more_info
    t1 = Time.zone.local(2026, 3, 9, 14, 30)
    safety_pending = eng.current_step
    eng.transition_to!(
      next_stage: Stage::MEE_SAFETY_REVIEW,
      reviewer: frank,
      action: ReviewerAction::REQUEST_MORE_INFO,
      comment: "I can't approve while purpose just says 'Make car go vroom'. Please describe the rig and where this assembly fits in the test cell."
    )
    safety_pending.update_columns(created_at: t1, updated_at: t1)
    eng.current_step.update_columns(created_at: t1, updated_at: t1)

    # 2026-03-13: Alex revises purpose
    t2 = Time.zone.local(2026, 3, 13, 9, 45)
    eng.log_creator_id = alex.id
    eng.update!(purpose: 'Drives the dyno test rig used for our combustion-cycle module. Replaces a failing unit after last term diagnostic.')
    eng.purchase_logs.where(field_changed: FieldChangedPurchase::PURPOSE).order(created_at: :desc).first&.update_columns(created_at: t2, updated_at: t2)

    # 2026-03-13 (same day, ~2hr later): Frank APPROVE
    t3 = Time.zone.local(2026, 3, 13, 11, 20)
    safety_revision = eng.current_step
    eng.transition_to!(
      next_stage: Stage::MEE_FINANCE_REVIEW,
      reviewer: frank,
      action: ReviewerAction::APPROVE,
      comment: 'Updated purpose is clearer, fits the safety scope. Approving.'
    )
    safety_revision.update_columns(created_at: t3, updated_at: t3)
    eng.current_step.update_columns(created_at: t3, updated_at: t3)

    # 2026-03-13 (same day, EOD): Bob request_more_info on budget
    t4 = Time.zone.local(2026, 3, 13, 16, 5)
    finance_pending = eng.current_step
    eng.transition_to!(
      next_stage: Stage::MEE_FINANCE_REVIEW,
      reviewer: bob,
      action: ReviewerAction::REQUEST_MORE_INFO,
      comment: 'This is the X-account, which we reserve for low-priority and social spending. Could you switch to the cost-centre budget for the rig hardware?'
    )
    finance_pending.update_columns(created_at: t4, updated_at: t4)
    eng.current_step.update_columns(created_at: t4, updated_at: t4)

    # 2026-03-25: Alex updates budget
    t5 = Time.zone.local(2026, 3, 25, 8, 30)
    eng.log_creator_id = alex.id
    eng.update!(budget: srl_cost_centre)
    eng.purchase_logs.where(field_changed: FieldChangedPurchase::BUDGET_ID).order(created_at: :desc).first&.update_columns(created_at: t5, updated_at: t5)

    # 2026-03-25 (same day): Bob APPROVE
    t6 = Time.zone.local(2026, 3, 25, 10, 15)
    finance_revision = eng.current_step
    eng.transition_to!(
      next_stage: Stage::ORDER_APPROVED,
      reviewer: bob,
      action: ReviewerAction::APPROVE,
      comment: 'Budget moved across, all good. Approving.'
    )
    finance_revision.update_columns(created_at: t6, updated_at: t6)
    eng.current_step.update_columns(created_at: t6, updated_at: t6)

    # 2026-04-01: Jordan marks ordered
    t7 = Time.zone.local(2026, 4, 1, 13, 40)
    order_approved_step = eng.current_step
    eng.mark_ordered!(user: jordan)
    order_approved_step.update_columns(created_at: t7, updated_at: t7)
    eng.current_step.update_columns(created_at: t7, updated_at: t7)
  end

  # ---- battery_pack: high-value open purchase to trigger budget warning ----
  unless Purchase.exists?(brief_description: 'Lithium battery pack for autonomous platform power system')
    puts '  [battery_pack] high-value pending finance review (drives the budget warning)...'
    bat = Purchase.create!(
      requestor: mia,
      cca: sheffield_robotics,
      supplier: rs_components,
      budget: srl_cost_centre,
      brief_description: 'Lithium battery pack for autonomous platform power system',
      purpose: 'Replaces the lead-acid pack in the autonomous platform with a 48V lithium pack — 30% lighter, doubles run time on the test loop.',
      risk_assessment_url: 'https://drive.google.com/file/d/SRL-bat-RA/view'
    )
    Item.create!(purchase: bat, description: '48V 30Ah lithium battery pack with BMS', product_code: 'RS-LI-4830', product_url: 'https://uk.rs-online.com/li-pack', quantity: 1, unit_cost: 3800.00, vat_included: false, is_original_purchase: true
    ).tap do |item|
      item.item_categories.create!(category: Category::ELECTRICAL, log_creator_id: mia.id, is_original_purchase: true)
      item.item_categories.create!(category: Category::CHEMICAL,   log_creator_id: mia.id, is_original_purchase: true)
    end
    Item.create!(purchase: bat, description: 'Lithium charger, 48V 10A, programmable', product_code: 'RS-CHG-4810', product_url: 'https://uk.rs-online.com/li-charger', quantity: 1, unit_cost: 380.00, vat_included: false, is_original_purchase: true
    ).tap do |item|
      item.item_categories.create!(category: Category::ELECTRICAL, log_creator_id: mia.id, is_original_purchase: true)
    end
    bat.submit!(user: mia)
    bat.transition_to!(next_stage: Stage::MEE_FINANCE_REVIEW, reviewer: frank, action: ReviewerAction::APPROVE, comment: 'RA covers the lithium handling and the BMS spec. Approving for finance review.')
  end

  # ==========================================================================
  # Section 12: Background filler purchases
  # ==========================================================================
  puts '[12/13] background filler purchases...'

  unless Purchase.exists?(brief_description: 'Energy Drinks')
    puts '  [filler] energy/peripherals/coffee/phone/hollows...'
    energy_purchase = Purchase.create!(
      requestor_id: alex.id, cca: sheffield_robotics, supplier: office_essentials, budget: srl_cost_centre,
      brief_description: 'Energy Drinks', purpose: 'Will give the team energy to complete their tasks.',
      untrusted_supplier_reason: 'They seemed fine in my opinion, they were so much cheaper than every other supplier'
    )
    peripherals_purchase = Purchase.create!(
      requestor_id: alex.id, cca: sheffield_robotics, supplier: office_essentials, budget: srl_cost_centre,
      brief_description: 'Peripherals for our custom setups', purpose: 'Needed in order to be able to interact with the custom, homemade setups we are building',
      untrusted_supplier_reason: 'They are the only supplier who seem to sell keyboards with kettle plug connectors (trust me, we need them to be kettle plugs)'
    )
    coffee_purchase = Purchase.create!(
      requestor_id: quincy.id, cca: formula_student, supplier: office_essentials, budget: fs_x_account,
      brief_description: 'Some Coffee for the team', purpose: 'Coffee makes us productive',
      untrusted_supplier_reason: 'comffee'
    )
    phone_purchase = Purchase.create!(
      requestor_id: eve.id, cca: physics, supplier: lab_equipment, budget: physics_budget,
      brief_description: 'Nuclear Reactor', purpose: 'Purely work purposes, promise'
    )
    hollow_one = Purchase.create!(requestor_id: alice.id, cca: sheffield_robotics, supplier: tech_supplier, budget: srl_cost_centre, brief_description: 'USB cables and connectors', purpose: 'Replacement USB-C and micro-USB cables for the autonomous platform testing setup')
    hollow_two = Purchase.create!(requestor_id: alice.id, cca: sheffield_robotics, supplier: office_essentials, budget: srl_cost_centre, brief_description: 'Soldering iron tips and solder', purpose: 'Consumables for ongoing PCB assembly and rework', technical_file_url: 'https://example.com/technical_file.pdf')
    hollow_three = Purchase.create!(requestor_id: alice.id, cca: sheffield_robotics, supplier: lab_equipment, budget: srl_cost_centre, brief_description: 'Calibration kit for test equipment', purpose: 'Annual calibration kit for dyno rig sensors', risk_assessment_url: 'https://example.com/risk_assessment.pdf')

    Item.insert_all!([
      { purchase_id: energy_purchase.id, description: 'Redbull', product_code: '1111', product_url: 'http://example.com/redbull', quantity: 10, unit_cost: 1.99, vat_included: true },
      { purchase_id: energy_purchase.id, description: 'Redbull Zero Sugar', product_code: '1112', product_url: 'http://example.com/redbull-zero-sugar', quantity: 10, unit_cost: 1.99, vat_included: true },
      { purchase_id: peripherals_purchase.id, description: 'Keyboard', product_code: 'qwerty', product_url: 'http://example.com/qwerty-keyboard', quantity: 3, unit_cost: 21.99, vat_included: true },
      { purchase_id: peripherals_purchase.id, description: 'Razer Mouse', product_code: 'R001', product_url: 'http://example.com/razer-mouse', quantity: 3, unit_cost: 23.59, vat_included: true },
      { purchase_id: peripherals_purchase.id, description: 'HP Monitor', product_code: 'HPZ2', product_url: 'http://example.com/hp-monitor', quantity: 3, unit_cost: 49.99, vat_included: true },
      { purchase_id: coffee_purchase.id, description: 'Coffee', product_code: '2308933', product_url: 'http://example.com/coffee', quantity: 2, unit_cost: 10.00, vat_included: true },
      { purchase_id: coffee_purchase.id, description: 'Decaffeinated Coffee', product_code: '2308532', product_url: 'http://example.com/coffee-decaf', quantity: 1, unit_cost: 10.00, vat_included: true },
      { purchase_id: phone_purchase.id, description: 'Phone', product_code: '2308934', product_url: 'http://example.com/phone', quantity: 1, unit_cost: 200.00, vat_included: true },
      { purchase_id: hollow_one.id, description: 'USB-C cable, 2m, 3A rated', product_code: '0000001', product_url: 'https://example.com/hollow_item', quantity: 1, unit_cost: 10.00, vat_included: true },
      { purchase_id: hollow_one.id, description: 'Micro-USB B cable, 1m', product_code: '0000002', product_url: 'https://example.com/hollow_item', quantity: 2, unit_cost: 10.00, vat_included: false },
      { purchase_id: hollow_two.id, description: 'Soldering iron tips pack (5 pcs)', product_code: '0000003', product_url: 'https://example.com/hollow_item', quantity: 3, unit_cost: 10.00, vat_included: false },
      { purchase_id: hollow_three.id, description: 'RTD temperature sensor calibration block', product_code: '0000004', product_url: 'https://example.com/hollow_item', quantity: 2, unit_cost: 10.00, vat_included: true },
      { purchase_id: hollow_three.id, description: 'Pressure transducer test kit', product_code: '0000005', product_url: 'https://example.com/hollow_item', quantity: 1, unit_cost: 10.00, vat_included: true },
      { purchase_id: hollow_three.id, description: 'Certified calibration reference standard', product_code: '0000006', product_url: 'https://example.com/hollow_item', quantity: 1, unit_cost: 10.00, vat_included: true }
    ])

    # initial REQUESTED + MEE_SAFETY_REVIEW pending steps for the four submitted ones
    [energy_purchase, peripherals_purchase, coffee_purchase, phone_purchase].each do |p|
      ApprovalStep.create!(reviewer: p.requestor, purchase: p, stage: Stage::REQUESTED)
      cs = ApprovalStep.create!(purchase: p, stage: Stage::MEE_SAFETY_REVIEW)
      p.update_columns(approval_step_id: cs.id)
    end

    # ENERGY: declined at safety
    energy_purchase.current_step.update!(reviewer: frank, reviewer_action: ReviewerAction::DECLINE, comment: 'This much caffeine and sugar is unsafe, and cannot be paid for or approved in any way by the university.')

    # PHONE: through to ordered
    phone_purchase.current_step.update!(reviewer: frank, reviewer_action: ReviewerAction::APPROVE)
    ApprovalStep.create!(reviewer: bob, stage: Stage::MEE_FINANCE_REVIEW, reviewer_action: ReviewerAction::APPROVE, purchase: phone_purchase)
    ApprovalStep.create!(stage: Stage::ORDER_APPROVED, purchase: phone_purchase, reviewer: jordan, reviewer_action: ReviewerAction::APPROVE)
    phone_recent = ApprovalStep.create!(stage: Stage::ORDER_PLACED, purchase: phone_purchase)
    phone_purchase.update_columns(approval_step_id: phone_recent.id)

    # PERIPHERALS, COFFEE: still sitting at safety review (no further action)

    # HOLLOW purchases
    ApprovalStep.create!(purchase_id: hollow_one.id, stage: Stage::ORDER_PLACED)
    ApprovalStep.create!(purchase_id: hollow_two.id, stage: Stage::ORDER_APPROVED, reviewer_action: ReviewerAction::APPROVE, reviewer_id: david.id)
    ApprovalStep.create!(purchase_id: hollow_three.id, stage: Stage::ORDER_APPROVED, reviewer_action: ReviewerAction::DECLINE, reviewer_id: david.id, comment: 'This purchase is not approved due to safety concerns.')

    hollow_one.update_columns(approval_step_id: ApprovalStep.find_by(purchase_id: hollow_one.id).id)
    hollow_two.update_columns(approval_step_id: ApprovalStep.find_by(purchase_id: hollow_two.id).id)
    hollow_three.update_columns(approval_step_id: ApprovalStep.find_by(purchase_id: hollow_three.id).id)
    hollow_two.update_columns(approval_step_id: ApprovalStep.create!(purchase_id: hollow_two.id, stage: Stage::ORDER_PLACED).id)
  end

  # ==========================================================================
  # Section 13: Notifications + per-user assignments
  # ==========================================================================
  puts '[13/13] notifications...'

  notifications_data = [
    ['Purchase Request Approved',     'Your purchase request has been approved.', Priority::NOT_URGENT],
    ['Purchase Request Rejected',     'Your purchase request has been rejected.', Priority::URGENT],
    ['Budget Update',                 'Your budget has been updated.', Priority::URGENT],
    ['New Purchase Request',          'A new purchase request has been made by this CCA.', Priority::NOT_URGENT],
    ['Purchase Request Under Review', 'Your purchase request is currently being reviewed.', Priority::URGENT],
    ['Unable To Order',               'Unable to order at this time. Please check the comments for the reason and provide an alternative if needed.', Priority::URGENT],
    ['Budget Warning',                'This would tip you over your allocated budget.', Priority::NOT_URGENT],
    ['More Info Needed',              'We require more information for this purchase request.', Priority::URGENT],
    ['Budget Too Low',                'WARNING: this request will send your budget below your allocated limit.', Priority::URGENT],
    ['Budgets Exhausted',             'WARNING: this request will exhaust all your budgets.', Priority::URGENT],
    ['Incompatible Items',            'Some of the items in this purchase request are incompatible with each other.', Priority::URGENT]
  ]
  notifications_data.each do |title, message, priority|
    Notification.find_or_create_by!(title: title) do |n|
      n.message = message
      n.priority = priority
    end
  end

  approved_n      = Notification.find_by!(title: 'Purchase Request Approved')
  more_info_n     = Notification.find_by!(title: 'More Info Needed')
  new_req_n       = Notification.find_by!(title: 'New Purchase Request')
  under_review_n  = Notification.find_by!(title: 'Purchase Request Under Review')
  budget_warn_n   = Notification.find_by!(title: 'Budget Warning')

  user_notif_assignments = [
    [alex,    more_info_n],
    [alex,    new_req_n],
    [frank,   new_req_n],
    [frank,   under_review_n],
    [bob,     budget_warn_n],
    [bob,     new_req_n],
    [jordan,  approved_n],
    [jordan,  new_req_n],
    [charlie, new_req_n],
    [harry,   approved_n],
    [harry,   more_info_n],
    [harry,   budget_warn_n]
  ]
  user_notif_assignments.each do |user, notif|
    UserNotification.find_or_create_by!(receiver_id: user.id, notification_id: notif.id)
  end

  puts 'Demo seed complete.'
end
