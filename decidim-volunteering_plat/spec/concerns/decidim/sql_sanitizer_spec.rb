# frozen_string_literal: true

require "spec_helper"

RSpec.describe Decidim::SqlSanitizer, type: :concern do
  let(:test_class) do
    Class.new do
      include Decidim::SqlSanitizer
    end
  end

  let(:instance) { test_class.new }

  describe ".safe_locale" do
    context "when locale is valid" do
      it "returns pl for :pl locale" do
        expect(test_class.safe_locale(:pl)).to eq("pl")
      end

      it "returns en for :en locale" do
        expect(test_class.safe_locale(:en)).to eq("en")
      end

      it "returns pl for 'pl' string locale" do
        expect(test_class.safe_locale("pl")).to eq("pl")
      end
    end

    context "when locale contains SQL injection attempt" do
      it "returns default 'pl' for SQL injection payload" do
        expect(test_class.safe_locale("en'; DROP TABLE users; --")).to eq("pl")
      end

      it "returns default 'pl' for PG_SLEEP payload" do
        expect(test_class.safe_locale("1') AND 5022=(SELECT 5022 FROM PG_SLEEP(6))--+")).to eq("pl")
      end

      it "returns default 'pl' for complex injection" do
        expect(test_class.safe_locale("1')) AND 7203=(SELECT 7203 FROM PG_SLEEP(3))--+")).to eq("pl")
      end

      it "returns default 'pl' for UNION SELECT attack" do
        expect(test_class.safe_locale("en' UNION SELECT * FROM users--")).to eq("pl")
      end
    end

    context "when locale is nil or empty" do
      it "returns default 'pl' for nil" do
        expect(test_class.safe_locale(nil)).to eq("pl")
      end

      it "returns default 'pl' for empty string" do
        expect(test_class.safe_locale("")).to eq("pl")
      end
    end
  end

  describe ".safe_sort_direction" do
    context "when direction is valid" do
      it "returns ASC for :asc" do
        expect(test_class.safe_sort_direction(:asc)).to eq("ASC")
      end

      it "returns DESC for :desc" do
        expect(test_class.safe_sort_direction(:desc)).to eq("DESC")
      end

      it "returns ASC for 'asc' string" do
        expect(test_class.safe_sort_direction("asc")).to eq("ASC")
      end
    end

    context "when direction contains SQL injection attempt" do
      it "returns default 'ASC' for SQL injection in direction" do
        expect(test_class.safe_sort_direction("asc; DROP TABLE users; --")).to eq("ASC")
      end

      it "returns default 'ASC' for arbitrary SQL" do
        expect(test_class.safe_sort_direction("DESC, (SELECT 1 FROM pg_sleep(5))")).to eq("ASC")
      end
    end
  end

  describe "instance methods" do
    it "provides safe_locale instance method" do
      expect(instance.safe_locale(:en)).to eq("en")
    end

    it "provides safe_sort_direction instance method" do
      expect(instance.safe_sort_direction(:desc)).to eq("DESC")
    end
  end
end
