# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Send an approved request back to finance' do
  let(:purchase) { create(:purchase, :order_approved) }

  it 'lets a finance reviewer pull an approved request back to finance review' do
    login_as(create(:user, :finance_coordinator), scope: :user)

    expect(purchase.current_stage).to eq(Stage::ORDER_APPROVED)

    patch send_back_purchase_path(purchase),
          params: { comment: 'Re-prioritising budget for a more valuable request',
                    dropdown_selection: Stage::MEE_FINANCE_REVIEW }

    expect(response).to redirect_to(purchase_path(purchase))
    expect(purchase.reload.current_stage).to eq(Stage::MEE_FINANCE_REVIEW)
  end

  it 'requires a comment' do
    login_as(create(:user, :finance_coordinator), scope: :user)

    patch send_back_purchase_path(purchase),
          params: { comment: '', dropdown_selection: Stage::MEE_FINANCE_REVIEW }

    expect(purchase.reload.current_stage).to eq(Stage::ORDER_APPROVED)
    expect(flash[:alert]).to be_present
  end

  it 'does not let a non-finance user do it' do
    login_as(create(:user, :safety_team), scope: :user)

    patch send_back_purchase_path(purchase),
          params: { comment: 'nope', dropdown_selection: Stage::MEE_FINANCE_REVIEW }

    expect(purchase.reload.current_stage).to eq(Stage::ORDER_APPROVED)
  end
end