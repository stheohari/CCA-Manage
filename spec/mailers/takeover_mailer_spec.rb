# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TakeoverMailer, type: :mailer do
  let(:cca)      { create(:cca, title: 'Computer Science') }
  let(:supplier) { create(:supplier) }
  let(:budget)   { create(:budget, cca: cca) }
  let(:displaced) do
    create(:user, user_type: UserType::ACADEMIC,
                  first_name: 'Alice', surname: 'Smith',
                  email: 'alice@sheffield.ac.uk')
  end
  let(:taker) do
    create(:user, user_type: UserType::ACADEMIC,
                  first_name: 'Bob', surname: 'Taker')
  end

  let(:purchase) do
    p = Purchase.create!(
      requestor: displaced, cca: cca, supplier: supplier, budget: budget,
      brief_description: 'Drone parts', purpose: 'Build'
    )
    p.submit!(user: displaced)
    p
  end

  describe '#takeover_notice' do
    let(:mail) do
      described_class.takeover_notice(purchase, taker, displaced, 'Alice on holiday')
    end

    it 'sends directly to the displaced user' do
      expect(mail.to).to eq([displaced.email])
    end

    it 'has a takeover-themed subject' do
      expect(mail.subject).to include('taken over')
    end

    it 'addresses the displaced user by first name' do
      expect(mail.body.encoded).to include('Alice')
    end

    it 'includes the takeover reason' do
      expect(mail.body.encoded).to include('Alice on holiday')
    end

    it 'mentions the taker' do
      expect(mail.body.encoded).to include('Bob Taker')
    end

    it 'includes the purchase description' do
      expect(mail.body.encoded).to include('Drone parts')
    end
  end
end
