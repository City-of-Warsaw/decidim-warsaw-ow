# frozen_string_literal: true

require "spec_helper"

describe Decidim::Volunteering::News::News do
  subject { news }

  let(:organization) { create(:organization) }
  let(:news) { create(:news, :published, organization:, highlight_position: 1, status: :active) }

  describe "validations" do
    it "is valid with a reserved highlight position" do
      expect(news).to be_valid
    end

    it "rejects a highlight position outside 1-3" do
      news.highlight_position = 4

      expect(news).not_to be_valid
    end

    it "does not allow two records in the same organization to share a position" do
      duplicate = build(:news, organization:, highlight_position: 1)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:highlight_position]).to be_present
    end

    it "allows the same position in another organization" do
      other = build(:news, highlight_position: 1)

      expect(other).to be_valid
    end
  end

  describe "#highlighted?" do
    it { is_expected.to be_highlighted }

    it "is false when the position is empty" do
      news.highlight_position = nil

      expect(news).not_to be_highlighted
    end
  end

  describe "#publicly_highlighted?" do
    it { is_expected.to be_publicly_highlighted }

    it "is false for an unpublished draft that reserved a position" do
      draft = create(:news, organization:, highlight_position: 1, published_at: nil, status: :active)

      expect(draft).not_to be_publicly_highlighted
    end

    it "is false when the visibility window has ended" do
      news.visibility_end_date = 1.hour.ago

      expect(news).not_to be_publicly_highlighted
    end
  end

  describe "clearing highlight_position" do
    it "keeps a reserved position on an unpublished draft" do
      draft = create(:news, organization:, highlight_position: 2, published_at: nil, status: :active)

      expect(draft.reload.highlight_position).to eq(2)
    end

    it "clears the position when the article is unpublished" do
      news.unpublish!

      expect(news.reload.highlight_position).to be_nil
    end

    it "clears the position when the article is archived" do
      news.update!(status: :archived)

      expect(news.reload.highlight_position).to be_nil
    end

    it "clears the position when the article is moved to trash" do
      news.update!(status: :deleted, deleted_at: Time.current)

      expect(news.reload.highlight_position).to be_nil
    end

    it "does not clear the position on a regular content update" do
      news.update!(slug: "updated-news-slug")

      expect(news.reload.highlight_position).to eq(1)
    end
  end

  describe "admin highlight filter" do
    let!(:plain) { create(:news, organization:, status: :active) }

    it "returns highlighted records when highlight_position_null is false" do
      result = described_class.ransack(highlight_position_null: "false").result

      expect(result).to include(news)
      expect(result).not_to include(plain)
    end

    it "returns records without a position when highlight_position_null is true" do
      result = described_class.ransack(highlight_position_null: "true").result

      expect(result).to include(plain)
      expect(result).not_to include(news)
    end
  end
end
