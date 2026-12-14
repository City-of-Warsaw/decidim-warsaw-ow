# frozen_string_literal: true

class ChangePostalCodeToTextInUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    change_column :decidim_volunteering_user_additional_data, :postal_code, :text
  end
end
