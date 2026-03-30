# frozen_string_literal: true

class PurchasesController < ApplicationController
  def index
    @purchases = Purchase.all
  end

  def new
    @purchase = Purchase.new
    load_categories
    @form_state = default_form_state
  end

  def create
    @purchase = Purchase.new
    load_categories

    errors = []
    budget = fetch_budget_for_current_user(errors)
    supplier = resolve_supplier(errors)
    items_payload = parse_items_payload(errors)

    purpose = normalise_text(params[:purpose], max_length: 1000)
    errors << 'Purpose is required.' if purpose.blank?

    risk_ass_covered = params[:risk_ass_covered]
    tech_file_needed = params[:tech_file_needed]

    risk_assessment_url = parse_optional_http_url(params[:risk_ass_url], field_name: 'Risk assessment URL',
                                                                         errors: errors)
    technical_file_url = parse_optional_http_url(params[:tech_file_url], field_name: 'Technical file URL',
                                                                         errors: errors)

    if risk_ass_covered == 'no' && risk_assessment_url.blank?
      errors << 'Risk assessment URL is required for items not covered by CCA risk assessment.'
    end

    if tech_file_needed == 'yes' && technical_file_url.blank?
      errors << 'You\'ve indicated a technical file is necessary for items in this request, please provide the file\'s URL in the correct field.'
    end

    untrusted_supplier_reason = nil
    if supplier&.trusted == false
      untrusted_supplier_reason = normalise_text(params[:supplier_reason], max_length: 500)
      errors << 'Reason for using a non-trusted supplier is required.' if untrusted_supplier_reason.blank?
    end

    if errors.any?
      @form_state = build_form_state_from_params(params)
      flash.now[:alert] = errors.join("\n")
      return render :new, status: :unprocessable_content
    end

    Purchase.transaction do
      supplier.save! if supplier.new_record?

      @purchase.assign_attributes(
        requestor: current_user,
        cca: budget.cca,
        budget: budget,
        supplier: supplier,
        purpose: purpose,
        brief_description: derive_brief_description(items_payload, purpose),
        risk_assessment_url: risk_assessment_url,
        technical_file_url: technical_file_url,
        untrusted_supplier_reason: untrusted_supplier_reason
      )
      @purchase.save!

      items_payload.each do |item_payload|
        item = @purchase.items.create!(
          description: item_payload[:description],
          product_code: item_payload[:product_code],
          product_url: item_payload[:product_url],
          quantity: item_payload[:quantity],
          unit_cost: item_payload[:unit_cost],
          vat_included: item_payload[:vat_included]
        )

        # Bypass ItemCategory callbacks here because ItemLog currently has a
        # broken association requiring purchase_id, which causes category save
        # failures despite valid item data.
        now = Time.current
        rows = item_payload[:categories].map do |category|
          { item_id: item.id, category: category, created_at: now, updated_at: now }
        end
        ItemCategory.insert_all!(rows) unless rows.empty?
      end
    end

    redirect_to new_purchase_path, notice: 'Purchase request submitted successfully.'
  rescue ActiveRecord::RecordInvalid => e
    @form_state = build_form_state_from_params(params)
    flash.now[:alert] = e.record.errors.full_messages.to_sentence
    render :new, status: :unprocessable_content
  end

  private

  def load_categories
    @categories = Category.all.map do |value|
      {
        value: value,
        text: Category.humanise(value)
      }
    end
  end

  def fetch_budget_for_current_user(errors)
    budget_id = integer_param(params[:budget])
    if budget_id.nil?
      errors << 'A valid budget must be selected.'
      return nil
    end

    budget = Budget.active.find_by(id: budget_id)
    if budget.nil?
      errors << 'Selected budget could not be found.'
      return nil
    end

    unless current_user.ccas.exists?(id: budget.cca_id)
      errors << 'Selected budget is not available for your account.'
      return nil
    end

    budget
  end

  def resolve_supplier(errors)
    supplier_input = normalise_text(params[:supplier], max_length: 255)
    if supplier_input.blank?
      errors << 'Supplier is required.'
      return nil
    end

    return build_other_supplier(errors) if supplier_input.casecmp('other').zero?

    supplier_code = extract_supplier_code(supplier_input)
    supplier = Supplier.active.find_by('LOWER(supplier_code) = ?', supplier_code.downcase)
    supplier ||= Supplier.active.find_by('LOWER(supplier_name) = ?', supplier_input.downcase)

    if supplier.nil?
      errors << 'Selected supplier is not recognised. Please choose a listed supplier or select Other.'
      return nil
    end

    supplier
  end

  def build_other_supplier(errors)
    supplier_name = normalise_text(params[:other_supplier], max_length: 255)
    supplier_code = normalise_text(params[:other_supplier_code], max_length: 100)

    errors << 'Other supplier name is required.' if supplier_name.blank?
    errors << 'Other supplier code is required.' if supplier_code.blank?
    return nil if errors.any?

    existing_supplier = Supplier.active.find_by('LOWER(supplier_code) = ?', supplier_code.downcase)
    return existing_supplier if existing_supplier

    Supplier.new(
      supplier_name: supplier_name,
      supplier_code: supplier_code,
      trusted: false
    )
  end

  def parse_items_payload(errors)
    unsafe_params = params.to_unsafe_h
    item_indices = item_indices_from_params(unsafe_params)

    if item_indices.empty?
      errors << 'At least one item is required.'
      return []
    end

    items = []

    item_indices.each do |index|
      item_errors = []

      description = normalise_text(unsafe_params["description_#{index}"], max_length: 1000)
      product_code = normalise_text(unsafe_params["item_cost_#{index}"], max_length: 255)
      product_url = parse_http_url(unsafe_params["item_url_#{index}"])
      quantity = decimal_param(unsafe_params["quantity_#{index}"])
      unit_cost = decimal_param(unsafe_params["unit_cost_#{index}"])
      vat_included = yes_no_param(unsafe_params["vat_included_#{index}"])
      categories = normalise_categories(unsafe_params["categories_#{index}"])

      item_errors << "Item #{index}: description is required." if description.blank?
      item_errors << "Item #{index}: product code is required." if product_code.blank?
      item_errors << "Item #{index}: product URL must be a valid http(s) URL." if product_url.nil?
      item_errors << "Item #{index}: quantity must be a valid positive number." if quantity.nil? || quantity <= 0
      if unit_cost.nil? || unit_cost.negative?
        item_errors << "Item #{index}: unit cost must be a valid non-negative number."
      end
      item_errors << "Item #{index}: VAT included must be yes or no." if vat_included.nil?
      item_errors << "Item #{index}: at least one valid category must be selected." if categories.empty?

      if item_errors.any?
        errors.concat(item_errors)
        next
      end

      items << {
        description: description,
        product_code: product_code,
        product_url: product_url,
        quantity: quantity,
        unit_cost: unit_cost,
        vat_included: vat_included,
        categories: categories
      }
    end

    if items.any? && items.sum { |item| item[:quantity] } != decimal_param(params[:total_quantity])
      errors << 'Total quantity must equal the sum of item quantities.'
    end
    if items.any? && items.sum { |item| item[:quantity] * item[:unit_cost] } != decimal_param(params[:total_cost])
      errors << 'Total cost must equal the sum of item costs.'
    end

    items
  end

  def derive_brief_description(items_payload, purpose)
    base_text = items_payload.first&.dig(:description) || purpose || 'Purchase request'
    base_text.to_s.truncate(120)
  end

  def normalise_categories(raw_value)
    Array(raw_value)
      .map { |value| normalise_text(value, max_length: 50) }
      .compact
      .select { |category| Category.valid?(category) }
      .uniq
  end

  def parse_optional_http_url(raw_value, field_name:, errors:)
    value = normalise_text(raw_value, max_length: 2000)
    return nil if value.blank?

    parsed = parse_http_url(value)
    if parsed.nil?
      errors << "#{field_name} must be a valid http(s) URL."
      return nil
    end

    parsed
  end

  def parse_http_url(raw_value)
    value = normalise_text(raw_value, max_length: 2000)
    return nil if value.blank?

    uri = URI.parse(value)
    return nil unless uri.is_a?(URI::HTTP) && uri.host.present?

    value
  rescue URI::InvalidURIError
    nil
  end

  def normalise_text(value, max_length: nil)
    normalised = value.to_s.strip.squish
    normalised = normalised.first(max_length) if max_length
    normalised.presence
  end

  def yes_no_param(value)
    case normalise_text(value)&.downcase
    when 'yes', 'true', '1'
      true
    when 'no', 'false', '0'
      false
    end
  end

  def decimal_param(value)
    stripped_value = normalise_text(value)
    return nil if stripped_value.nil?

    BigDecimal(stripped_value)
  rescue ArgumentError
    nil
  end

  def integer_param(value)
    stripped_value = normalise_text(value)
    return nil unless stripped_value&.match?(/\A\d+\z/)

    stripped_value.to_i
  end

  def extract_supplier_code(value)
    normalise_text(value.to_s.split.first, max_length: 100).to_s
  end

  def default_form_state
    {
      budget: nil,
      no_of_items: nil,
      risk_ass_covered: 'yes',
      tech_file_needed: 'no',
      risk_ass_url: nil,
      tech_file_url: nil,
      purpose: nil,
      supplier: nil,
      other_supplier: nil,
      other_supplier_code: nil,
      supplier_reason: nil,
      items: [
        {
          index: 1,
          description: nil,
          categories: [],
          item_cost: nil,
          item_url: nil,
          quantity: nil,
          unit_cost: nil,
          vat_included: nil
        }
      ]
    }
  end

  def build_form_state_from_params(raw_params)
    unsafe_params = raw_params.to_unsafe_h
    state = {
      budget: normalise_text(unsafe_params['budget']),
      no_of_items: normalise_text(unsafe_params['no_of_items']),
      risk_ass_covered: normalise_text(unsafe_params['risk_ass_covered'])&.downcase || 'yes',
      tech_file_needed: normalise_text(unsafe_params['tech_file_needed'])&.downcase || 'no',
      risk_ass_url: normalise_text(unsafe_params['risk_ass_url'], max_length: 2000),
      tech_file_url: normalise_text(unsafe_params['tech_file_url'], max_length: 2000),
      purpose: normalise_text(unsafe_params['purpose'], max_length: 1000),
      supplier: normalise_text(unsafe_params['supplier'], max_length: 255),
      other_supplier: normalise_text(unsafe_params['other_supplier'], max_length: 255),
      other_supplier_code: normalise_text(unsafe_params['other_supplier_code'], max_length: 100),
      supplier_reason: normalise_text(unsafe_params['supplier_reason'], max_length: 500),
      items: []
    }

    item_indices = item_indices_from_params(unsafe_params)
    state[:items] = item_indices.map do |index|
      {
        index: index.to_i,
        description: normalise_text(unsafe_params["description_#{index}"], max_length: 1000),
        categories: normalise_categories(unsafe_params["categories_#{index}"]),
        item_cost: normalise_text(unsafe_params["item_cost_#{index}"], max_length: 255),
        item_url: normalise_text(unsafe_params["item_url_#{index}"], max_length: 2000),
        quantity: normalise_text(unsafe_params["quantity_#{index}"], max_length: 50),
        unit_cost: normalise_text(unsafe_params["unit_cost_#{index}"], max_length: 50),
        vat_included: normalise_text(unsafe_params["vat_included_#{index}"])&.downcase
      }
    end

    state[:items] = default_form_state[:items] if state[:items].empty?
    state
  end

  def item_indices_from_params(raw_params)
    raw_params.keys.filter_map do |key|
      key.match(/\A(?:description|item_cost|item_url|quantity|unit_cost|vat_included|categories)_(\d+)\z/)&.captures&.first
    end.uniq.sort_by(&:to_i)
  end
end
