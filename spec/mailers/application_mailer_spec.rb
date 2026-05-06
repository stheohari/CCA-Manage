# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ApplicationMailer do
  it 'sets the default from address to CCAManage <no-reply@sheffield.ac.uk>' do
    expect(described_class.default[:from]).to eq('CCAManage <no-reply@sheffield.ac.uk>')
  end

  it 'uses the mailer layout' do
    expect(described_class._layout).to eq('mailer')
  end

  it 'inherits from ActionMailer::Base' do
    expect(described_class.ancestors).to include(ActionMailer::Base)
  end
end
