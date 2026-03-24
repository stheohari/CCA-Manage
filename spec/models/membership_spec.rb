# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Membership, type: :model do
  describe 'associations' do
    it 'belongs to a user' do
      membership = create(:membership)
      expect(membership.user).to be_a(User)
    end

    it 'belongs to a CCA' do
      membership = create(:membership)
      expect(membership.cca).to be_a(Cca)
    end

    it 'optionally belongs to an assigner' do
      assigner = create(:user)
      membership = create(:membership, assigned_by: assigner)
      expect(membership.assigned_by).to eq(assigner)
    end

    it 'optionally belongs to a team_role' do
      TeamRole.find_or_create_by!(role_name: 'finance_officer', role_type: 'student')
      membership = create(:membership, role_name_id: 'finance_officer')
      expect(membership.team_role).to be_a(TeamRole)
    end
  end

  describe 'validations' do
    describe 'role_name_id' do
      it 'allows nil (regular member)' do
        membership = build(:membership, role_name_id: nil)
        expect(membership).to be_valid
      end

      %w[finance_officer safety_officer project_lead].each do |role|
        it "allows #{role}" do
          TeamRole.find_or_create_by!(role_name: role, role_type: 'student')
          membership = build(:membership, role_name_id: role)
          expect(membership).to be_valid
        end
      end

      it 'rejects invalid roles' do
        membership = build(:membership, role_name_id: 'president')
        expect(membership).not_to be_valid
        expect(membership.errors[:role_name_id]).to be_present
      end
    end

    describe 'one active membership per user' do
      it 'prevents a second active membership' do
        user = create(:user)
        create(:membership, user: user)
        second = build(:membership, user: user, cca: create(:cca))
        expect(second).not_to be_valid
        expect(second.errors[:user_id]).to include('already has an active CCA membership')
      end

      it 'allows a new membership after the previous one is revoked' do
        user = create(:user)
        create(:membership, :revoked, user: user)
        new_membership = build(:membership, user: user, cca: create(:cca))
        expect(new_membership).to be_valid
      end

      it 'allows re-joining the same CCA after revocation' do
        user = create(:user)
        cca = create(:cca)
        create(:membership, :revoked, user: user, cca: cca)
        expect(build(:membership, user: user, cca: cca)).to be_valid
      end
    end
  end

  describe 'scopes' do
    let!(:active_membership) { create(:membership) }
    let!(:revoked_membership) { create(:membership, :revoked) }

    describe '.active' do
      it 'returns only active memberships' do
        expect(described_class.active).to include(active_membership)
        expect(described_class.active).not_to include(revoked_membership)
      end
    end

    describe '.revoked' do
      it 'returns only revoked memberships' do
        expect(described_class.revoked).to include(revoked_membership)
        expect(described_class.revoked).not_to include(active_membership)
      end
    end

    describe '.for_cca' do
      it 'filters by CCA' do
        expect(described_class.for_cca(active_membership.cca_id)).to include(active_membership)
        expect(described_class.for_cca(active_membership.cca_id)).not_to include(revoked_membership)
      end
    end
  end

  describe '#active?' do
    it 'returns true when revoked_at is nil' do
      expect(build(:membership).active?).to be true
    end

    it 'returns false when revoked_at is set' do
      expect(build(:membership, :revoked).active?).to be false
    end
  end

  describe '#revoke!' do
    include ActiveSupport::Testing::TimeHelpers

    it 'sets revoked_at to current time' do
      membership = create(:membership)
      travel_to Time.zone.local(2026, 3, 12, 12, 0, 0) do
        membership.revoke!
        expect(membership.revoked_at).to eq(Time.zone.local(2026, 3, 12, 12, 0, 0))
      end
    end
  end
end
