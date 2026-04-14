# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ApplicationHelper, type: :helper do
  describe '#get_nav_link_active' do
    it 'returns active class for current page' do
      allow(helper).to receive(:current_page?).and_return(true)
      expect(helper.get_nav_link_active('/')).to eq('nav-link active')
    end

    it 'returns inactive class for other pages' do
      allow(helper).to receive(:current_page?).and_return(false)
      expect(helper.get_nav_link_active('/other')).to eq('nav-link')
    end
  end

  describe '#format_value_as_gbp' do
    it 'formats a number as GBP' do
      result = helper.format_value_as_gbp(100)
      expect(result).to include('100')
      expect(result).to start_with('£')
    end

    it 'shows two decimal places' do
      result = helper.format_value_as_gbp(49.5)
      expect(result).to eq('£49.50')
    end

    it 'handles zero' do
      result = helper.format_value_as_gbp(0)
      expect(result).to eq('£0.00')
    end
  end
end
