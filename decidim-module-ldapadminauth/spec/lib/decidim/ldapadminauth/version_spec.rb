# frozen_string_literal: true

require "spec_helper"

module Decidim
  describe Ldapadminauth do
    subject { described_class }

    it "has version" do
      expect(subject.version).to eq("0.32.0")
    end
  end
end
