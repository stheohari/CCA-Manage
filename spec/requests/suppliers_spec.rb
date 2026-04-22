# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Suppliers', type: :request do
  let(:finance_staff) { create(:user, :finance_coordinator, user_type: UserType::STAFF) }
  let(:student) { create(:user, user_type: UserType::ACADEMIC) }

  describe 'GET /suppliers' do
    before { login_as(finance_staff, scope: :user) }

    it 'returns a successful response' do
      get suppliers_path
      expect(response).to have_http_status(:ok)
    end

    it 'shows existing suppliers' do
      Supplier.create!(supplier_name: 'Test Supplies', supplier_code: 'TS-99', trusted: true)
      get suppliers_path
      expect(response.body).to include('Test Supplies')
    end

    it 'supports search by name' do
      Supplier.create!(supplier_name: 'Unique Vendor', supplier_code: 'UV-01', trusted: true)
      get suppliers_path, params: { q: { supplier_code_or_supplier_name_cont: 'Unique' } }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Unique Vendor')
    end

    it 'supports filtering by trusted status' do
      get suppliers_path, params: { q: { trusted_eq: 'true' } }
      expect(response).to have_http_status(:ok)
    end

    it 'supports pagination' do
      get suppliers_path, params: { per_page: 5 }
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'GET /suppliers/:id' do
    let(:supplier) { Supplier.create!(supplier_name: 'Detail Co', supplier_code: 'DC-01', trusted: true) }
    before { login_as(finance_staff, scope: :user) }

    it 'returns a successful response' do
      get supplier_path(supplier)
      expect(response).to have_http_status(:ok)
    end

    it 'shows supplier details' do
      get supplier_path(supplier)
      expect(response.body).to include('Detail Co')
      expect(response.body).to include('DC-01')
    end
  end

  describe 'GET /suppliers/new' do
    before { login_as(finance_staff, scope: :user) }

    it 'returns a successful response' do
      get new_supplier_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'POST /suppliers' do
    before { login_as(finance_staff, scope: :user) }

    it 'creates a supplier' do
      expect {
        post suppliers_path, params: { supplier: { supplier_name: 'New Co', supplier_code: 'NC-01', trusted: true } }
      }.to change(Supplier, :count).by(1)

      expect(response).to have_http_status(:see_other)
    end

    it 'rejects invalid supplier' do
      expect {
        post suppliers_path, params: { supplier: { supplier_name: '', supplier_code: '', trusted: true } }
      }.not_to change(Supplier, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'GET /suppliers/:id/edit' do
    let(:supplier) { Supplier.create!(supplier_name: 'Edit Co', supplier_code: 'EC-01', trusted: true) }
    before { login_as(finance_staff, scope: :user) }

    it 'returns a successful response' do
      get edit_supplier_path(supplier)
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'PATCH /suppliers/:id' do
    let(:supplier) { Supplier.create!(supplier_name: 'Old Name', supplier_code: 'ON-01', trusted: true) }
    before { login_as(finance_staff, scope: :user) }

    it 'updates the supplier' do
      patch supplier_path(supplier), params: { supplier: { supplier_name: 'New Name' } }
      expect(supplier.reload.supplier_name).to eq('New Name')
      expect(response).to have_http_status(:see_other)
    end
  end

  describe 'DELETE /suppliers/:id' do
    let!(:supplier) { Supplier.create!(supplier_name: 'Delete Co', supplier_code: 'DEL-01', trusted: false) }
    before { login_as(finance_staff, scope: :user) }

    it 'soft-deletes the supplier' do
      delete supplier_path(supplier)
      expect(supplier.reload.discarded_at).not_to be_nil
      expect(response).to have_http_status(:see_other)
    end
  end

  describe 'GET /suppliers/upload' do
    before { login_as(finance_staff, scope: :user) }

    it 'returns a successful response' do
      get suppliers_upload_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'POST /suppliers/upload' do
    before { login_as(finance_staff, scope: :user) }

    it 'rejects upload with no file' do
      post suppliers_upload_path
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'GET /api/suppliers/:search_string' do
    before { login_as(finance_staff, scope: :user) }

    it 'returns JSON results' do
      Supplier.create!(supplier_name: 'Searchable Inc', supplier_code: 'SRCH-01', trusted: true)
      get '/api/suppliers/Searchable/5'
      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include('application/json')
    end
  end

  describe 'access control' do
    it 'denies student access to suppliers index' do
      login_as(student, scope: :user)
      get suppliers_path
      expect(response).to have_http_status(:forbidden).or redirect_to(root_path)
    end

    it 'denies student access to create supplier' do
      login_as(student, scope: :user)
      get new_supplier_path
      expect(response).to have_http_status(:forbidden).or redirect_to(root_path)
    end
  end
end
