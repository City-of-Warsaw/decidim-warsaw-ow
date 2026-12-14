# frozen_string_literal: true

require "spec_helper"

describe Decidim::Volunteering::News::Admin::UpdateNews do
  subject { described_class.new(form, news) }

  let(:organization) { create(:organization, available_locales: [:en]) }
  let(:user) { create(:user, :admin, :confirmed, organization:) }
  let(:news) { create(:news, :published, organization:, author: user, status: :active) }
  let(:invalid) { false }
  let(:highlight_position) { 2 }
  let(:form) do
    double(
      invalid?: invalid,
      title: news.title,
      body: news.body,
      lead: news.lead,
      slug: news.slug,
      visibility_start_date: news.visibility_start_date,
      visibility_end_date: news.visibility_end_date,
      meta_title: news.meta_title,
      meta_description: news.meta_description,
      highlight_position:,
      featured_image: nil,
      remove_featured_image: false,
      organization:,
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
    it "stores the highlight position" do
      expect { subject.call }.to broadcast(:ok)
      expect(news.reload.highlight_position).to eq(2)
    end
  end
end
