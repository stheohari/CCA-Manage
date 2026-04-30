# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FilterPartialHelper do
  describe '#get_active_sort_key' do
    it 'returns blank sort when nil' do
      expect(helper.get_active_sort_key(nil)).to eq('')
    end

    it 'returns sort name and direction' do
      sort = double(name: 'created_at', dir: 'asc')
      expect(helper.get_active_sort_key(sort)).to eq('created_at asc')
    end
  end

  describe '#current_sort_label' do
    let(:q) { double(sorts: []) }
    let(:sorts) { [['Newest', 'updated_at desc'], ['Oldest', 'updated_at asc']] }

    it 'returns blank label when no active sort' do
      expect(helper.current_sort_label(q, sorts)).to eq('')
    end

    it 'returns matching sort label' do
      sort = double(name: 'updated_at', dir: 'asc')
      q_with_sort = double(sorts: [sort])
      expect(helper.current_sort_label(q_with_sort, sorts)).to eq('Sort: Oldest')
    end
  end

  describe '#toggle_current' do
    it 'returns active class when sort matches' do
      sort = double(name: 'updated_at', dir: 'desc')
      q = double(sorts: [sort])
      expect(helper.toggle_current(q, 'updated_at desc')).to include('active')
    end

    it 'returns inactive class when sort does not match' do
      sort = double(name: 'updated_at', dir: 'desc')
      q = double(sorts: [sort])
      expect(helper.toggle_current(q, 'created_at asc')).not_to include('active')
    end
  end

  describe '#get_active_filters' do
    it 'returns nil when no params' do
      expect(helper.get_active_filters(nil)).to be_nil
    end

    it 'returns filter list from params' do
      allow(helper).to receive(:params).and_return(
        ActionController::Parameters.new(
          q: { s: 'updated_at desc', cont: '', trusted_eq: 'true' }
        )
      )
      result = helper.get_active_filters(nil)
      expect(result).to eq([%w[trusted_eq true]])
    end

    it 'expands array values' do
      allow(helper).to receive(:params).and_return(
        ActionController::Parameters.new(
          q: { s: 'updated_at desc', cont: '', item_categories_category_in: %w[electrical mechanical] }
        )
      )
      result = helper.get_active_filters(nil)
      expect(result).to include(%w[item_categories_category_in electrical])
      expect(result).to include(%w[item_categories_category_in mechanical])
    end

    it 'skips blank values' do
      allow(helper).to receive(:params).and_return(
        ActionController::Parameters.new(
          q: { s: 'updated_at desc', cont: '', trusted_eq: '' }
        )
      )
      result = helper.get_active_filters(nil)
      expect(result).to eq([])
    end
  end

  describe '#remove_filter_path' do
    it 'returns a URL string' do
      allow(helper.request).to receive_messages(
        query_parameters: { 'q' => { 'trusted_eq' => 'true', 's' => 'updated_at desc' } }, path: '/items'
      )
      result = helper.remove_filter_path('trusted_eq', 'true')
      expect(result).to start_with('/items')
      expect(result).to be_a(String)
    end
  end

  describe '#attr_to_label' do
    it 'returns Trained Users >= label' do
      expect(helper.attr_to_label('total_trained_gteq')).to eq('Trained Users >= ')
    end

    it 'returns Trained Users <= label' do
      expect(helper.attr_to_label('total_trained_lteq')).to eq('Trained Users <= ')
    end

    it 'returns Created After label' do
      expect(helper.attr_to_label('user_created_at_date_gteq')).to eq('Created After ')
    end

    it 'returns Created Before label' do
      expect(helper.attr_to_label('user_created_at_date_lteq')).to eq('Created Before ')
    end

    it 'returns Updated After label' do
      expect(helper.attr_to_label('user_updated_at_date_gteq')).to eq('Updated After ')
    end

    it 'returns Updated Before label' do
      expect(helper.attr_to_label('user_updated_at_date_lteq')).to eq('Updated Before ')
    end

    it 'returns Deactivated After label' do
      expect(helper.attr_to_label('user_discarded_at_date_gteq')).to eq('Deactivated After ')
    end

    it 'returns Deactivated Before label' do
      expect(helper.attr_to_label('user_discarded_at_date_lteq')).to eq('Deactivated Before ')
    end

    it 'returns Created After label' do
      expect(helper.attr_to_label('created_date_gteq')).to eq('Created After ')
    end

    it 'returns Created Before label' do
      expect(helper.attr_to_label('created_date_lteq')).to eq('Created Before ')
    end

    it 'returns Completed After label' do
      expect(helper.attr_to_label('completed_at_date_gteq')).to eq('Completed After ')
    end

    it 'returns Completed Before label' do
      expect(helper.attr_to_label('completed_at_date_lteq')).to eq('Completed Before ')
    end

    it 'returns Allocated After label' do
      expect(helper.attr_to_label('allocated_at_date_gteq')).to eq('Allocated After ')
    end

    it 'returns Allocated Before label' do
      expect(helper.attr_to_label('allocated_at_date_lteq')).to eq('Allocated Before ')
    end

    it 'returns Module Title = label' do
      expect(helper.attr_to_label('training_module_title_in')).to eq('Module Title = ')
    end

    it 'returns Training Type = label' do
      expect(helper.attr_to_label('training_module_training_type_in')).to eq('Training Type = ')
    end

    it 'returns Training Type = label' do
      expect(helper.attr_to_label('training_type_in')).to eq('Training Type = ')
    end

    it 'returns Staff Role = label' do
      expect(helper.attr_to_label('active_staff_accesses_role_in')).to eq('Staff Role = ')
    end

    it 'returns User Type = label' do
      expect(helper.attr_to_label('user_type_in')).to eq('User Type = ')
    end

    it 'returns Category = label' do
      expect(helper.attr_to_label('active_item_categories_category_in')).to eq('Category = ')
    end

    it 'returns Category = label' do
      expect(helper.attr_to_label('active_items_item_categories_category_in')).to eq('Category = ')
    end

    it 'returns Unit Cost >= £label' do
      expect(helper.attr_to_label('unit_cost_gteq')).to eq('Unit Cost >= £')
    end

    it 'returns Unit Cost <= £label' do
      expect(helper.attr_to_label('unit_cost_lteq')).to eq('Unit Cost <= £')
    end

    it 'returns Total Cost >= £label' do
      expect(helper.attr_to_label('total_cost_gteq')).to eq('Total Cost >= £')
    end

    it 'returns Total Cost <= £label' do
      expect(helper.attr_to_label('total_cost_lteq')).to eq('Total Cost <= £')
    end

    it 'returns Trusted Supplier = label' do
      expect(helper.attr_to_label('purchase_supplier_trusted_eq')).to eq('Trusted Supplier = ')
    end

    it 'returns Trusted Supplier = label' do
      expect(helper.attr_to_label('trusted_eq')).to eq('Trusted Supplier = ')
    end

    it 'returns Trusted Supplier = label' do
      expect(helper.attr_to_label('supplier_trusted_eq')).to eq('Trusted Supplier = ')
    end

    it 'returns Purchased By = label' do
      expect(helper.attr_to_label('purchase_cca_title_in')).to eq('Purchased By = ')
    end

    it 'returns Purchased By = label' do
      expect(helper.attr_to_label('cca_title_in')).to eq('Purchased By = ')
    end

    it 'returns Approval Stage = label' do
      expect(helper.attr_to_label('purchase_current_step_stage_eq')).to eq('Approval Stage = ')
    end

    it 'returns Approval Stage = label' do
      expect(helper.attr_to_label('current_step_stage_eq')).to eq('Approval Stage = ')
    end

    it 'returns Status = label' do
      expect(helper.attr_to_label('current_step_computed_status_in')).to eq('Status = ')
    end

    it 'returns Submit After label' do
      expect(helper.attr_to_label('created_at_date_gteq')).to eq('Submit After ')
    end

    it 'returns Submit Before label' do
      expect(helper.attr_to_label('created_at_date_lteq')).to eq('Submit Before ')
    end

    it 'returns fallback for unknown attribute' do
      expect(helper.attr_to_label('unknown_attr')).to include('label unset')
    end
  end
end
