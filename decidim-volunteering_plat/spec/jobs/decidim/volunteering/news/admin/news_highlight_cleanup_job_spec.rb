# frozen_string_literal: true

require "spec_helper"

describe Decidim::Volunteering::News::Admin::NewsHighlightCleanupJob do
  let(:organization) { create(:organization) }
  let!(:expired) do
    create(
      :news,
      :published,
      :highlighted,
      organization:,
      status: :active,
      visibility_end_date: 1.hour.ago
    )
  end
  let!(:current) do
    create(
      :news,
      :published,
      organization:,
      status: :active,
      highlight_position: 2,
      visibility_end_date: 1.hour.from_now
    )
  end
  let!(:without_end_date) do
    create(
      :news,
      :published,
      organization:,
      status: :active,
      highlight_position: 3,
      visibility_end_date: nil
    )
  end

  it "clears highlight positions whose visibility window has ended" do
    described_class.perform_now

    expect(expired.reload.highlight_position).to be_nil
    expect(current.reload.highlight_position).to eq(2)
    expect(without_end_date.reload.highlight_position).to eq(3)
  end
end
