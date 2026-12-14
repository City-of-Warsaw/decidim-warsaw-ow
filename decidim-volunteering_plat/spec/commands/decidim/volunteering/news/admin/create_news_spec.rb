# frozen_string_literal: true

require "spec_helper"

describe Decidim::Volunteering::News::Admin::CreateNews do
  subject { described_class.new(form, organization, user) }

  let(:organization) { create(:organization, available_locales: [:en]) }
  let(:user) { create(:user, :admin, :confirmed, organization:) }
  let(:invalid) { false }
  let(:highlight_position) { 1 }
  let(:form) do
    double(
      invalid?: invalid,
      title: { en: "News title" },
      body: { en: "News body" },
      lead: { en: "News lead" },
      slug: "news-slug",
      visibility_start_date: nil,
      visibility_end_date: nil,
      meta_title: {},
      meta_description: {},
      highlight_position:,
      featured_image: nil,
      remove_featured_image: false,
      current_user: user
    )
  end

  context "when the form is invalid" do
    let(:invalid) { true }

    it "broadcasts invalid" do
      expect { subject.call }.to broadcast(:invalid)
    end
  end

  context "when everything is ok" do
    it "creates the news with the highlight position" do
      expect { subject.call }.to change(Decidim::Volunteering::News::News, :count).by(1)
      expect(Decidim::Volunteering::News::News.last.highlight_position).to eq(1)
    end
  end
end
