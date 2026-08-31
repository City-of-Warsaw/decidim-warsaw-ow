# frozen_string_literal: true

require "spec_helper"

RSpec.describe Decidim::DiacriticInsensitiveSearch, type: :concern do
  let(:test_class) do
    Class.new do
      include Decidim::DiacriticInsensitiveSearch
    end
  end

  describe ".normalize_search_term" do
    it "transliterates Polish characters and downcases the term" do
      expect(test_class.normalize_search_term("Łukasz")).to eq("lukasz")
      expect(test_class.normalize_search_term("WaŻNe")).to eq("wazne")
    end

    it "escapes SQL LIKE special characters" do
      expect(test_class.normalize_search_term("100%")).to eq("100\\%")
    end

    it "returns nil for blank terms" do
      expect(test_class.normalize_search_term(nil)).to be_nil
      expect(test_class.normalize_search_term("")).to be_nil
    end
  end

  describe ".diacritic_insensitive_like" do
    it "builds a normalized LIKE condition" do
      expect(test_class.diacritic_insensitive_like("decidim_users.name")).to eq(
        "TRANSLATE(LOWER(decidim_users.name), 'ąćęłńóśźż', 'acelnoszz') LIKE :term"
      )
    end
  end
end
