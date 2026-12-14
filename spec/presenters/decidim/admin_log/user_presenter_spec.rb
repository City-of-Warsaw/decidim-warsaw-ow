# frozen_string_literal: true

require "rails_helper"

RSpec.describe Decidim::AdminLog::UserPresenter do
  def action_key(action, user_id:, resource_id:, extra: {})
    log = instance_double(
      Decidim::ActionLog,
      action:,
      user_id:,
      resource_id:,
      extra:
    )
    described_class.new(log, nil).send(:action_string)
  end

  it "presents an update by the same user as a self update" do
    expect(action_key("update", user_id: 7, resource_id: 7)).to eq("decidim.admin_log.user.self_update")
  end

  it "presents an update by another user as an admin update" do
    expect(action_key("update", user_id: 3, resource_id: 7)).to eq("decidim.admin_log.user.update")
  end

  it "presents an update flagged as self updated even when the actor differs" do
    extra = { "extra" => { "self_updated" => true } }

    expect(action_key("update", user_id: 3, resource_id: 7, extra:)).to eq("decidim.admin_log.user.self_update")
  end

  it "presents a deletion by the same user as a self destroy" do
    expect(action_key("delete", user_id: 7, resource_id: 7)).to eq("decidim.admin_log.user.self_destroy")
  end

  it "presents a deletion by another user as an admin delete" do
    expect(action_key("delete", user_id: 3, resource_id: 7)).to eq("decidim.admin_log.user.delete")
  end

  it "presents a self deletion with a reason" do
    extra = { "extra" => { "self_destroyed" => true, "delete_reason" => "Moved away" } }

    expect(action_key("delete", user_id: 3, resource_id: 7, extra:)).to eq("decidim.admin_log.user.self_destroy_with_reason")
  end
end
