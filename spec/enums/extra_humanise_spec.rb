# frozen_string_literal: true

require 'rails_helper'

# Covers the enum class methods that the shared each_enum_spec does not
# touch: ReviewerAction.humanise_past_tense, ReviewerAction.values, and
# the BudgetType.from_humanised reverse lookup.

RSpec.describe 'Extra enum humanise helpers' do
  describe ReviewerAction do
    describe '.humanise_past_tense' do
      it 'returns the past tense form for every valid value' do
        expect(ReviewerAction.humanise_past_tense('approve')).to eq('Approved')
        expect(ReviewerAction.humanise_past_tense('decline')).to eq('Declined')
        expect(ReviewerAction.humanise_past_tense('request_more_info')).to eq('Requested More Info')
        expect(ReviewerAction.humanise_past_tense('send_to_previous_stage')).to eq('Sent to Previous Stage')
        expect(ReviewerAction.humanise_past_tense('withdraw')).to eq('Withdrawn')
        expect(ReviewerAction.humanise_past_tense('unable_to_order')).to eq('Unable to Order')
      end

      it 'raises ArgumentError for an unknown value' do
        expect { ReviewerAction.humanise_past_tense('not_a_real_action') }
          .to raise_error(ArgumentError)
      end
    end

    describe '.values' do
      it 'returns the same array as VALUES' do
        expect(ReviewerAction.values).to eq(ReviewerAction::VALUES)
      end
    end
  end

  describe BudgetType do
    describe '.from_humanised' do
      it 'maps Cost Centre back to cost_centre' do
        expect(BudgetType.from_humanised('Cost Centre')).to eq('cost_centre')
      end

      it 'maps X Account back to x_account' do
        expect(BudgetType.from_humanised('X Account')).to eq('x_account')
      end

      it 'raises ArgumentError for an unknown label' do
        expect { BudgetType.from_humanised('Not A Real Label') }
          .to raise_error(ArgumentError)
      end
    end
  end
end
