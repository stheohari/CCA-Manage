# frozen_string_literal: true

require 'rails_helper'

RSpec.describe UsersHelper do
  describe '#get_tab_from_user_type' do
    it 'returns "academics" for ACADEMIC' do
      expect(helper.get_tab_from_user_type(UserType::ACADEMIC)).to eq('academics')
    end

    it 'returns "staff" for STAFF' do
      expect(helper.get_tab_from_user_type(UserType::STAFF)).to eq('staff')
    end

    it 'returns "unset" for NONE' do
      expect(helper.get_tab_from_user_type(UserType::NONE)).to eq('unset')
    end

    it 'returns nil for an unknown user_type' do
      expect(helper.get_tab_from_user_type('something_else')).to be_nil
    end
  end

  describe '#get_user_type_desc' do
    it 'returns a description mentioning CCAs for ACADEMIC' do
      expect(helper.get_user_type_desc(UserType::ACADEMIC)).to include('CCAs')
    end

    it 'returns a description starting with Staff for STAFF' do
      expect(helper.get_user_type_desc(UserType::STAFF)).to start_with('Staff')
    end

    it 'returns the unset copy for NONE' do
      expect(helper.get_user_type_desc(UserType::NONE)).to include('no permissions')
    end

    it 'returns nil for an unknown user_type' do
      expect(helper.get_user_type_desc('something_else')).to be_nil
    end
  end

  describe '#get_radio_class' do
    it 'returns the disabled style when is_disabled_button is true' do
      out = helper.get_radio_class(true)
      expect(out).to include('pe-none')
      expect(out).to include('opacity-50')
    end

    it 'returns the enabled style when is_disabled_button is false' do
      out = helper.get_radio_class(false)
      expect(out).to include('cursor-pointer')
      expect(out).not_to include('pe-none')
    end
  end
end
