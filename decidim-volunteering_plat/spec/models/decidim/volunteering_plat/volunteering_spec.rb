# frozen_string_literal: true

require "spec_helper"

module Decidim
  # describe VolunteeringPlat::Volunteering do
  #   subject { volunteering }

  #   let(:volunteering) { build(:volunteering) }

  #   it { is_expected.to be_valid }
  #   it { is_expected.to be_versioned }

  #   include_examples "publicable"
  #   include_examples "resourceable"

  #   describe "scopes" do
  #     describe "public_spaces" do
  #       let!(:private_volunteering) { create(:volunteering, :private, :opaque) }
  #       let!(:private_transparent_volunteering) { create(:volunteering, :private, :transparent) }
  #       let!(:public_volunteering) { create(:volunteering, :public) }

  #       it "returns the public ones" do
  #         expect(described_class.public_spaces).to include private_transparent_volunteering
  #         expect(described_class.public_spaces).to include public_volunteering
  #         expect(described_class.public_spaces).not_to include private_volunteering
  #       end
  #     end

  #     describe "active_spaces" do
  #       let!(:private_volunteering) { create(:volunteering, :private, :opaque) }
  #       let!(:private_transparent_volunteering) { create(:volunteering, :private, :transparent) }
  #       let!(:public_volunteering) { create(:volunteering, :public) }

  #       it "returns the public ones" do
  #         expect(described_class.active_spaces).to include private_transparent_volunteering
  #         expect(described_class.active_spaces).to include public_volunteering
  #         expect(described_class.active_spaces).not_to include private_volunteering
  #       end
  #     end

  #     describe "future_spaces" do
  #       it "returns none" do
  #         expect(described_class.future_spaces).to eq ApplicationRecord.none.to_a
  #       end
  #     end

  #     describe "past_spaces" do
  #       it "returns none" do
  #         expect(described_class.past_spaces).to eq ApplicationRecord.none.to_a
  #       end
  #     end
  #   end
  # end
end
