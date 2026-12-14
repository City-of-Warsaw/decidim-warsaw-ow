# frozen_string_literal: true

require "rails_helper"

# WUM-2856: Ransack 4 raises when a model does not allowlist its searchable attributes, so searching and sorting
# the offer catalogs and the document templates in the admin panel ended with an error.
RSpec.describe Decidim::Volunteering::Ransackable do
  {
    Decidim::Volunteering::Offers::OfferCatalog => { search: { name_cont: "a" }, sorts: %w(name share created_at) },
    Decidim::Volunteering::DocumentGenerator::DocumentTemplate => { search: { template_type_eq: "institution" }, sorts: %w(name created_at) }
  }.each do |model, config|
    describe model.name do
      it "searches without an error" do
        expect { model.ransack(config[:search]).result.to_a }.not_to raise_error
      end

      config[:sorts].each do |attribute|
        it "sorts by #{attribute} without an error" do
          expect { model.ransack(s: "#{attribute} desc").result.to_a }.not_to raise_error
        end
      end

      it "does not allow searching by sensitive attributes" do
        expect(model.ransackable_attributes).not_to include(match(Decidim::Volunteering::Ransackable::SENSITIVE_ATTRIBUTES))
      end
    end
  end
end
