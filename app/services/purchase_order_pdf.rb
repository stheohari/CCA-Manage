# frozen_string_literal: true

# Generates the branded purchase-order PDF for an approved or ordered
# purchase request.
#
# Built on Prawn. Renders the header, purchase details, items table,
# totals, approval history, footer, and page numbers when
# `.new(purchase)` is called, then the document is available via the
# Prawn::View `render` method.
#
# @example Render a PDF response
#   send_data PurchaseOrderPdf.new(@purchase).render,
#             filename: 'CCAManage-Purchase.pdf', type: 'application/pdf'
class PurchaseOrderPdf
  Prawn::Fonts::AFM.hide_m17n_warning = true
  include Prawn::View

  UOS_PURPLE = '440099'
  LIGHT_BG = 'F2EEFA'

  # Builds the full PDF document for the given purchase as soon as the
  # object is constructed. After `.new(purchase)`, call `.render` (from
  # Prawn::View) to get the PDF bytes. Uses only active items and the
  # most recent budget datum for the totals section.
  #
  # @param purchase [Purchase] an approved or ordered purchase request
  def initialize(purchase)
    @purchase = purchase
    @items = purchase.items.active
    @total_cost = @items.sum(&:total_cost)
    @budget_datum = purchase.budget.budget_data.order(created_at: :desc).first

    font_size 10
    build_pdf
  end

  private

  def build_pdf
    header
    move_down 20
    purchase_details
    move_down 20
    items_table
    move_down 20
    totals
    move_down 30
    approval_history
    footer
    page_numbers
  end

  def header
    text 'CCAmanage', size: 24, style: :bold, color: UOS_PURPLE
    text 'Purchase Order', size: 16, color: UOS_PURPLE
    move_down 5
    stroke_color UOS_PURPLE
    stroke_horizontal_rule
    move_down 10
    text "Purchase ##{@purchase.id}", size: 12, style: :bold
    text "Date: #{@purchase.created_at.strftime('%d %B %Y')}"
    text "Status: #{Stage.humanise(@purchase.current_stage)}"
  end

  def purchase_details
    text 'Purchase Details', size: 14, style: :bold, color: UOS_PURPLE
    move_down 5

    data = [
      ['CCA', @purchase.cca.title],
      ['Requestor', @purchase.requestor.full_name],
      ['Description', @purchase.brief_description],
      ['Purpose', @purchase.purpose],
      ['Supplier', "#{@purchase.supplier.supplier_name} (#{@purchase.supplier.supplier_code})"],
      ['Trusted Supplier', @purchase.supplier.trusted ? 'Yes' : 'No'],
      ['Budget Code', "#{@purchase.budget.cost_code} (#{BudgetType.humanise(@purchase.budget.budget_type)})"]
    ]

    data << ['Risk Assessment', @purchase.risk_assessment_url] if @purchase.risk_assessment_url.present?
    data << ['Technical File', @purchase.technical_file_url] if @purchase.technical_file_url.present?
    data << ['Non-Trusted Supplier Reason', @purchase.untrusted_supplier_reason] if @purchase.untrusted_supplier_reason.present?

    table(data, width: bounds.width) do |t|
      t.cells.padding = [5, 8]
      t.cells.borders = [:bottom]
      t.cells.border_color = 'CCCCCC'
      t.columns(0).font_style = :bold
      t.columns(0).width = 160
    end
  end

  def items_table
    text 'Items', size: 14, style: :bold, color: UOS_PURPLE
    move_down 5

    header_row = %w[Description Code Qty Unit\ Cost VAT Total]

    rows = @items.map do |item|
      [
        item.description,
        item.product_code,
        item.quantity.to_s,
        format_currency(item.unit_cost),
        item.vat_included ? 'Incl.' : '+20%',
        format_currency(item.total_cost)
      ]
    end

    table([header_row] + rows, width: bounds.width, header: true) do |t|
      t.cells.padding = [5, 6]
      t.cells.borders = [:bottom]
      t.cells.border_color = 'CCCCCC'
      t.row(0).font_style = :bold
      t.row(0).background_color = LIGHT_BG
      t.columns(2..5).align = :right
      t.columns(0).width = 180
    end
  end

  def totals
    budget_value = @budget_datum&.value || 0

    data = [
      ['Total Items', @items.sum(&:quantity).to_s],
      ['Total Cost', format_currency(@total_cost)],
      ['Budget Remaining', format_currency(budget_value)]
    ]

    table(data, position: :right, width: 250) do |t|
      t.cells.padding = [5, 8]
      t.cells.borders = [:bottom]
      t.cells.border_color = 'CCCCCC'
      t.columns(0).font_style = :bold
      t.columns(1).align = :right
    end
  end

  def approval_history
    text 'Approval History', size: 14, style: :bold, color: UOS_PURPLE
    move_down 5

    steps = @purchase.approval_steps.order(:created_at)

    if steps.empty?
      text 'No approval history.', color: '999999'
      return
    end

    header_row = %w[Date Stage Reviewer Action Comment]

    rows = steps.map do |step|
      [
        step.created_at.strftime('%d/%m/%Y %H:%M'),
        Stage.humanise(step.stage),
        step.reviewer&.full_name || 'Pending',
        step.reviewer_action ? ReviewerAction.humanise(step.reviewer_action) : 'Awaiting review',
        step.comment || ''
      ]
    end

    table([header_row] + rows, width: bounds.width, header: true) do |t|
      t.cells.padding = [4, 5]
      t.cells.borders = [:bottom]
      t.cells.border_color = 'CCCCCC'
      t.cells.size = 8
      t.row(0).font_style = :bold
      t.row(0).background_color = LIGHT_BG
      t.row(0).size = 9
      t.columns(4).width = 150
    end
  end

  def footer
    move_down 30
    stroke_color 'CCCCCC'
    stroke_horizontal_rule
    move_down 5
    text "Generated by CCAmanage on #{Date.current.strftime('%d %B %Y')}",
         size: 8, color: '999999', align: :center
    text 'Faculty of Engineering, University of Sheffield',
         size: 8, color: '999999', align: :center
  end

  def format_currency(amount)
    "\u00A3#{'%.2f' % amount}"
  end

  def page_numbers
    number_pages 'Page <page> of <total>',
                 at: [bounds.right - 100, -5],
                 size: 8,
                 color: '999999'
  end
end
