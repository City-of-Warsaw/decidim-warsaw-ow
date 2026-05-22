# frozen_string_literal: true

require "spec_helper"

describe Decidim::VolunteeringPlat do
  describe "platform roles" do
    it "has the expected roles" do
      expect(Decidim::VolunteeringPlat::ROLES).to eq(%w(vplat_organizer vplat_partner vplat_volunteer))
      expect(Decidim.config.user_roles).to eq(%w(admin user_manager vplat_organizer vplat_partner vplat_volunteer))
    end

    describe "#role" do
      subject { described_class.role(name) }

      let(:name) { :vplat_organizer }

      context "when using the exact name" do
        it { is_expected.to eq("vplat_organizer") }
      end

      context "when using the simplified name" do
        let(:name) { :partner }

        it { is_expected.to eq("vplat_partner") }
      end

      context "when using a wrong name" do
        let(:name) { :voluntier }

        it "raises naming exception" do
          expect { subject }.to raise_error(StandardError)
        end
      end
    end
  end
end
