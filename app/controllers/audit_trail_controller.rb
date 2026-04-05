# frozen_string_literal: true

# Cross-purchase searchable audit trail for MEE staff (REQ-41).
# Aggregates approval steps, purchase field changes, and item field changes
# into a single chronological, filterable view.
class AuditTrailController < ApplicationController
  before_action :authorize_audit_trail

  def index
    entries = build_audit_entries

    # Apply filters
    entries = apply_search_filter(entries)
    entries = apply_cca_filter(entries)
    entries = apply_action_type_filter(entries)

    # Sort newest first
    entries.sort_by! { |e| e[:timestamp] }.reverse!

    # Manual pagination
    @page = (params[:page] || 1).to_i
    @per_page = 25
    @total = entries.length
    @total_pages = (@total / @per_page.to_f).ceil
    @page = [[@page, 1].max, [@total_pages, 1].max].min
    @entries = entries.slice((@page - 1) * @per_page, @per_page) || []
  end

  private

  def authorize_audit_trail
    authorize! :read, :audit_trail
  end

  def build_audit_entries
    entries = []
    entries.concat(approval_step_entries)
    entries.concat(purchase_log_entries)
    entries.concat(item_log_entries)
    entries
  end

  def apply_search_filter(entries)
    search_term = params.dig(:q, :search).to_s.strip.downcase
    return entries if search_term.blank?

    entries.select do |entry|
      entry[:description].downcase.include?(search_term) ||
        entry[:actor].downcase.include?(search_term) ||
        entry[:cca].downcase.include?(search_term) ||
        entry[:purchase_description].downcase.include?(search_term)
    end
  end

  def apply_cca_filter(entries)
    cca_filter = params.dig(:q, :cca).to_s.strip
    return entries if cca_filter.blank?

    entries.select { |entry| entry[:cca] == cca_filter }
  end

  def apply_action_type_filter(entries)
    action_filter = params.dig(:q, :action_type).to_s.strip
    return entries if action_filter.blank?

    entries.select { |entry| entry[:action_type] == action_filter }
  end

  def approval_step_entries
    ApprovalStep.includes(:reviewer, purchase: [:cca, :requestor])
                .where.not(reviewer_action: nil)
                .map do |step|
      {
        timestamp: step.updated_at,
        action_type: 'approval_action',
        actor: step.reviewer&.full_name || 'System',
        description: "#{ReviewerAction.humanise(step.reviewer_action)} at #{Stage.humanise(step.stage)}",
        comment: step.comment,
        cca: step.purchase.cca.title,
        purchase_id: step.purchase.id,
        purchase_description: step.purchase.brief_description,
        requestor: step.purchase.requestor.full_name
      }
    end
  end

  def purchase_log_entries
    PurchaseLog.includes(:creator, purchase: [:cca, :requestor])
               .map do |log|
      {
        timestamp: log.created_at,
        action_type: 'field_change',
        actor: log.creator.full_name,
        description: "Changed #{FieldChangedPurchase.humanise(log.field_changed).downcase}: " \
                     "\"#{log.old_value}\" to \"#{log.new_value}\"",
        comment: nil,
        cca: log.purchase.cca.title,
        purchase_id: log.purchase.id,
        purchase_description: log.purchase.brief_description,
        requestor: log.purchase.requestor.full_name
      }
    end
  end

  def item_log_entries
    ItemLog.includes(:creator, item: { purchase: [:cca, :requestor] })
           .map do |log|
      {
        timestamp: log.created_at,
        action_type: 'item_change',
        actor: log.creator.full_name,
        description: "Changed #{FieldChangedItem.humanise(log.field_changed).downcase} " \
                     "on item \"#{log.item.description}\": " \
                     "\"#{log.old_value}\" to \"#{log.new_value}\"",
        comment: nil,
        cca: log.item.purchase.cca.title,
        purchase_id: log.item.purchase.id,
        purchase_description: log.item.purchase.brief_description,
        requestor: log.item.purchase.requestor.full_name
      }
    end
  end
end
