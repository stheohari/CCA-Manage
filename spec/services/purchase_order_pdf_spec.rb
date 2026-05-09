# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PurchaseOrderPdf do
  let(:cca) { create(:cca, title: 'Formula Student') }
  let(:supplier) { create(:supplier, supplier_name: 'RS Components', supplier_code: 'RS-001', trusted: true) }
  let(:budget) { create(:budget, cca: cca) }
  let!(:budget_datum) { create(:budget_datum, budget: budget, value: 1000) }
  let(:requestor) { create(:user, first_name: 'Alex', surname: 'Test') }

  let(:purchase_attrs) do
    {
      brief_description: 'Oscilloscope for telemetry',
      purpose: 'Build the data acquisition rig',
      cca: cca, requestor: requestor,
      supplier: supplier, budget: budget
    }
  end

  let(:purchase) do
    p = Purchase.create!(purchase_attrs)
    p.items.create!(
      description: 'Tektronix oscilloscope',
      product_code: 'TBS1052B',
      product_url: 'https://example.com/oscilloscope',
      quantity: 1,
      unit_cost: 450,
      vat_included: true,
      is_original_purchase: true,
    )
    p.submit!(user: requestor)
    p.reload
  end

  describe '#render' do
    subject(:pdf_bytes) { described_class.new(purchase).render }

    it 'returns a non-empty byte string' do
      expect(pdf_bytes).to be_a(String)
      expect(pdf_bytes.bytesize).to be > 1000
    end

    it 'starts with the PDF magic bytes' do
      expect(pdf_bytes[0, 5]).to eq('%PDF-')
    end
  end

  context 'with a non-trusted supplier and a justification' do
    let(:supplier) { create(:supplier, supplier_name: 'Niche Supplier', supplier_code: 'NS-001', trusted: false) }
    let(:purchase_attrs) do
      {
        brief_description: 'Specialist part',
        purpose: 'Custom build',
        cca: cca, requestor: requestor,
        supplier: supplier, budget: budget,
        untrusted_supplier_reason: 'Specialist component not in SAP'
      }
    end

    it 'renders without raising' do
      expect { described_class.new(purchase).render }.not_to raise_error
    end
  end

  context 'with risk assessment and technical file URLs' do
    let(:purchase_attrs) do
      {
        brief_description: 'Risky purchase',
        purpose: 'Testing',
        cca: cca, requestor: requestor,
        supplier: supplier, budget: budget,
        risk_assessment_url: 'https://example.com/ra.pdf',
        technical_file_url: 'https://example.com/tech.pdf'
      }
    end

    it 'renders without raising' do
      expect { described_class.new(purchase).render }.not_to raise_error
    end
  end

  context 'with approval history' do
    let(:reviewer) { create(:user, first_name: 'Frank', surname: 'Safety') }

    before do
      purchase
      ApprovalStep.create!(
        purchase: purchase,
        stage: Stage::MEE_SAFETY_REVIEW,
        reviewer: reviewer,
        reviewer_action: ReviewerAction::APPROVE,
        comment: 'Safe to proceed'
      )
    end

    it 'renders without raising' do
      expect { described_class.new(purchase).render }.not_to raise_error
    end
  end

  context 'with multiple items and mixed VAT' do
    before do
      purchase
      purchase.items.create!(
        description: 'Cable kit', product_code: 'CK-12',
        product_url: 'https://example.com/cables',
        quantity: 5, unit_cost: 7.50, vat_included: false, is_original_purchase: true
      )
    end

    it 'renders without raising' do
      expect { described_class.new(purchase).render }.not_to raise_error
    end
  end
end
