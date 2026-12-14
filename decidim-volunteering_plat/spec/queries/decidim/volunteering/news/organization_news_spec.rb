# frozen_string_literal: true

require "spec_helper"

describe Decidim::Volunteering::News::OrganizationNews do
  subject { described_class.new(organization) }

  let(:organization) { create(:organization) }

  def create_visible_news(**attributes)
    create(
      :news,
      :published,
      organization:,
      status: :active,
      **attributes
    )
  end

  describe "#homepage" do
    let!(:newest) { create_visible_news(published_at: 1.hour.ago, slug: "newest-news") }
    let!(:middle) { create_visible_news(published_at: 1.day.ago, slug: "middle-news") }
    let!(:oldest) { create_visible_news(published_at: 1.week.ago, slug: "oldest-news") }

    it "returns the three newest articles when nothing is highlighted for the homepage" do
      expect(subject.homepage).to eq([newest, middle, oldest])
    end

    it "puts the visible position 1 article first and fills the rest with newest others" do
      oldest.update!(highlight_position: 1)

      expect(subject.homepage).to eq([oldest, newest, middle])
    end

    it "ignores an unpublished article that reserved position 1" do
      create(
        :news,
        organization:,
        status: :active,
        published_at: nil,
        highlight_position: 1,
        slug: "draft-highlight"
      )

      expect(subject.homepage).to eq([newest, middle, oldest])
    end

    it "does not promote position 2 to the first homepage slot" do
      extra = create_visible_news(published_at: 2.weeks.ago, slug: "position-two-news", highlight_position: 2)

      expect(subject.homepage).to eq([newest, middle, oldest])
      expect(subject.homepage).not_to include(extra)
    end
  end

  describe "#highlighted" do
    let!(:position_two) { create_visible_news(published_at: 1.hour.ago, slug: "second-highlight", highlight_position: 2) }
    let!(:position_one) { create_visible_news(published_at: 1.day.ago, slug: "first-highlight", highlight_position: 1) }
    let!(:regular) { create_visible_news(published_at: 2.days.ago, slug: "regular-news") }

    it "returns visible highlights ordered by position, not publication date" do
      position_three = create_visible_news(
        published_at: 1.minute.ago,
        slug: "third-highlight",
        highlight_position: 3
      )

      expect(subject.highlighted).to eq([position_one, position_two, position_three])
    end

    it "excludes unpublished highlights" do
      create(:news, organization:, status: :active, published_at: nil, highlight_position: 3, slug: "draft-third")

      expect(subject.highlighted.map(&:highlight_position)).to eq([1, 2])
    end
  end
end
