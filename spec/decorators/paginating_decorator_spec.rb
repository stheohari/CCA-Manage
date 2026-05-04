# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PaginatingDecorator do
  it 'inherits from Draper::CollectionDecorator' do
    expect(described_class.ancestors).to include(Draper::CollectionDecorator)
  end

  it 'includes Draper::AutomaticDelegation' do
    expect(described_class.ancestors).to include(Draper::AutomaticDelegation)
  end

  it 'wraps a collection so size delegates to the underlying array' do
    items = [create(:supplier), create(:supplier)]
    decorated = described_class.new(items)
    expect(decorated.size).to eq(2)
  end
end
