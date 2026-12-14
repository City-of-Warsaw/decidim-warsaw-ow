# frozen_string_literal: true

require "rails_helper"

RSpec.describe Decidim::AdminLog::OrganizationPresenter do
  def action_key(action)
    log = instance_double(Decidim::ActionLog, action:)
    described_class.new(log, nil).send(:action_string)
  end

  it "presents a users export with its own translation key" do
    expect(action_key("export_users")).to eq("decidim.admin_log.organization.export_users")
  end

  it "presents an organizations export with its own translation key" do
    expect(action_key("export_institutions")).to eq("decidim.admin_log.organization.export_institutions")
  end

  it "keeps the offers export key" do
    expect(action_key("export_offers")).to eq("decidim.admin_log.organization.export_offers")
  end

  it "keeps organization updates on the default key" do
    expect(action_key("update")).to eq("decidim.admin_log.organization.update")
  end
end
