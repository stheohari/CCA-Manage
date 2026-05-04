# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ApplicationDecorator do
  describe '.collection_decorator_class' do
    it 'returns PaginatingDecorator' do
      expect(described_class.collection_decorator_class).to eq(PaginatingDecorator)
    end
  end

  it 'inherits from Draper::Decorator' do
    expect(described_class.ancestors).to include(Draper::Decorator)
  end
end
