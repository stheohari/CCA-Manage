# frozen_string_literal: true

require 'rails_helper'

RSpec.describe EscalationMailer, type: :mailer do
  let(:cca)       { create(:cca, title: 'Computer Science') }
  let(:supplier)  { create(:supplier) }
  let(:budget)    { create(:budget, cca: cca) }
  let(:requestor) do
    create(:user, user_type: UserType::ACADEMIC, first_name: 'Alice', surname: 'Smith')
  end
  let(:reviewer) { create(:user, :safety_team, first_name: 'Sam', surname: 'Reviewer') }
  let(:lead)     { create(:user, user_type: UserType::ACADEMIC, first_name: 'Lee', surname: 'Leadson') }

  let(:purchase) do
    p = Purchase.create!(
      requestor: requestor, cca: cca, supplier: supplier, budget: budget,
      brief_description: 'Drone telemetry kit', purpose: 'Build for FS'
    )
    p.submit!(user: requestor)
    p.escalate!(escalator: reviewer, comment: 'Need second opinion')
    p
  end

  describe '#notify_academic_leads' do
    let(:recipients) { [lead, requestor] }
    let(:mail)       { described_class.notify_academic_leads(purchase, recipients) }
 
    it 'has the right subject' do
      expect(mail.subject).to include('Purchase request escalated')
      expect(mail.subject).to include('Computer Science')
    end

    it 'sends to no-reply with recipients in bcc' do
      expect(mail.to).to eq(['no-reply@sheffield.ac.uk'])
      expect(mail.bcc).to match_array(recipients.map(&:email))
    end

    it 'is from the configured no-reply address' do
      expect(mail.from).to eq(['no-reply@sheffield.ac.uk'])
      expect(mail[:from].formatted).to eq(['CCAManage <no-reply@sheffield.ac.uk>'])
    end

    it 'includes the escalation reason' do
      expect(mail.body.encoded).to include('Need second opinion')
    end

    it 'includes the requestor full name' do
      expect(mail.body.encoded).to include('Alice Smith')
    end

    it 'includes the escalator full name' do
      expect(mail.body.encoded).to include('Sam Reviewer')
    end

    it 'F-069 has no Reply-To header so replies route through the platform, not email' do
      expect(mail.reply_to).to be_nil
    end
  end
end
