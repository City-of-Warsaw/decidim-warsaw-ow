# frozen_string_literal: true

require "spec_helper"

describe KrsValidator do
  let(:form_class) do
    Class.new(Decidim::Form) do
      def self.model_name
        ActiveModel::Name.new(self, nil, "Institution")
      end

      attribute :krs, String
      validates :krs, krs: true
    end
  end

  it "accepts a blank KRS" do
    expect(form_class.new(krs: "")).to be_valid
  end

  it "accepts a 10-digit KRS" do
    expect(form_class.new(krs: "0000012345")).to be_valid
  end

  # GUS can return an old registry number such as "887/91" (WUM-2848).
  ["887/91", "123456789", "12345678901"].each do |krs|
    it "rejects #{krs.inspect} with the translated KRS message" do
      form = form_class.new(krs:)

      expect(form).not_to be_valid
      I18n.with_locale(:pl) do
        expect(form.errors[:krs]).to eq(["Numer KRS musi składać się z 10 cyfr"])
      end
    end
  end
end
