# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ApprovalStageBadgeDecorator do
  describe '#badge' do
    subject(:badge) { described_class.new(step).badge }

    let(:step) { ApprovalStep.new(reviewer_action: action) }

    context 'when reviewer_action is nil (still pending)' do
      let(:action) { nil }

      it { is_expected.to include('Pending') }
      it { is_expected.to include('badge-warning') }
    end

    context 'when reviewer_action is approve' do
      let(:action) { ReviewerAction::APPROVE }

      it { is_expected.to include('Approved') }
      it { is_expected.to include('badge-success') }
    end

    context 'when reviewer_action is decline' do
      let(:action) { ReviewerAction::DECLINE }

      it { is_expected.to include('Rejected') }
      it { is_expected.to include('badge-danger') }
    end

    context 'when reviewer_action is request_more_info' do
      let(:action) { ReviewerAction::REQUEST_MORE_INFO }

      it { is_expected.to include('More Info Requested') }
      it { is_expected.to include('badge-info') }
    end

    context 'when reviewer_action is send_to_previous_stage' do
      let(:action) { ReviewerAction::SEND_TO_PREVIOUS_STAGE }

      it { is_expected.to include('Sent Back') }
      it { is_expected.to include('badge-info') }
    end

    context 'when reviewer_action is withdraw' do
      let(:action) { ReviewerAction::WITHDRAW }

      it { is_expected.to include('Withdrew') }
      it { is_expected.to include('badge-warning') }
    end

    context 'when reviewer_action is an unknown value' do
      let(:action) { 'not_a_known_action' }

      it { is_expected.to include('Unknown Status') }
      it { is_expected.to include('badge-secondary') }
    end
  end
end
