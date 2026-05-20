# frozen_string_literal: true

require 'rails_helper'

# Additional coverage for FilterPartialHelper: get_active_limit,
# remove_filter_path multi-select behaviour, humanise_computed_status_value
# (every branch), and the attr_to_label entries the existing spec
# does not exercise.

RSpec.describe FilterPartialHelper, type: :helper do
  describe '#get_active_limit' do
    it 'returns true when params[:per_page] equals the value' do
      allow(helper).to receive(:params).and_return(ActionController::Parameters.new(per_page: '25'))
      expect(helper.get_active_limit(25)).to be true
    end

    it 'returns false when params[:per_page] differs from the value' do
      allow(helper).to receive(:params).and_return(ActionController::Parameters.new(per_page: '25'))
      expect(helper.get_active_limit(50)).to be false
    end

    it 'defaults to true for the value 10 when params[:per_page] is blank' do
      allow(helper).to receive(:params).and_return(ActionController::Parameters.new)
      expect(helper.get_active_limit(10)).to be true
    end

    it 'defaults to false for non 10 values when params[:per_page] is blank' do
      allow(helper).to receive(:params).and_return(ActionController::Parameters.new)
      expect(helper.get_active_limit(25)).to be false
    end
  end

  describe '#remove_filter_path with a multi select array filter' do
    it 'removes only the chosen value from the array' do
      allow(helper.request).to receive_messages(
        query_parameters: { 'q' => { 'item_categories_category_in' => %w[electrical mechanical], 's' => 'updated_at desc' } }.with_indifferent_access,
        path: '/items'
      )
      result = helper.remove_filter_path('item_categories_category_in', 'electrical')
      expect(result).to start_with('/items')
      expect(result).to include('mechanical')
      expect(result).not_to include('electrical')
    end

    it 'drops the key entirely when the array becomes empty' do
      allow(helper.request).to receive_messages(
        query_parameters: { 'q' => { 'item_categories_category_in' => ['electrical'], 's' => 'updated_at desc' } }.with_indifferent_access,
        path: '/items'
      )
      result = helper.remove_filter_path('item_categories_category_in', 'electrical')
      expect(result).not_to include('item_categories_category_in')
    end
  end

  describe '#humanise_computed_status_value' do
    it 'humanises pending_review' do
      expect(helper.humanise_computed_status_value('pending_review')).to eq('Review Pending')
    end

    it 'humanises request_more_info' do
      expect(helper.humanise_computed_status_value('request_more_info')).to eq('Changes Required')
    end

    it 'humanises decline' do
      expect(helper.humanise_computed_status_value('decline')).to eq('Request Declined')
    end

    it 'humanises approved_status' do
      expect(helper.humanise_computed_status_value('approved_status')).to eq('Order Approved')
    end

    it 'humanises placed_status' do
      expect(helper.humanise_computed_status_value('placed_status')).to eq('Order Placed')
    end

    it 'falls back with a helpful message for unknown values' do
      expect(helper.humanise_computed_status_value('not_a_real_status')).to include('label unset')
    end
  end

  describe '#attr_to_label (entries the main spec does not cover)' do
    {
      'total_members_gteq'                    => 'Total Members >= ',
      'total_members_lteq'                    => 'Total Members <= ',
      'total_requests_gteq'                   => 'Total Requests >= ',
      'total_requests_lteq'                   => 'Total Requests <= ',
      'usage_count_gteq'                      => 'Usage Count >= ',
      'usage_count_lteq'                      => 'Usage Count <= ',
      'role_created_at_date_gteq'             => 'Created After ',
      'role_created_at_date_lteq'             => 'Created Before ',
      'supplier_created_at_date_gteq'         => 'Created After ',
      'supplier_created_at_date_lteq'         => 'Created Before ',
      'cca_updated_at_date_gteq'              => 'Updated After ',
      'cca_updated_at_date_lteq'              => 'Updated Before ',
      'role_type_in'                          => 'Role Type = ',
      'active_academic_accesses_cca_title_in' => 'CCA = ',
    }.each do |attr, expected|
      it "labels #{attr} as #{expected.inspect}" do
        expect(helper.attr_to_label(attr)).to eq(expected)
      end
    end
  end
end
