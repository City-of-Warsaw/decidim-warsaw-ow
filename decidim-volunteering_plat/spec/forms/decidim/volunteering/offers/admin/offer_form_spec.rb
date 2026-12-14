# frozen_string_literal: true

require "spec_helper"

describe Decidim::Volunteering::Offers::Admin::OfferForm do
  subject { described_class.from_params(attributes) }

  let(:attributes) { {} }

  describe "Decidim 0.32 attachment compatibility" do
    context "when no files are submitted" do
      it "exposes empty attachment collections" do
        expect(subject.add_attachments).to eq([])
        expect(subject.attachments).to eq([])
      end
    end

    context "when documents are submitted" do
      let(:attributes) do
        {
          add_documents: [
            { title: "Rules", file: "signed-id" },
            ""
          ]
        }
      end

      it "exposes submitted documents as add_attachments" do
        expect(subject.add_attachments).to eq([{ "title" => "Rules", "file" => "signed-id" }])
      end
    end
  end
end
