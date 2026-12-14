# This migration comes from decidim_volunteering_plat (originally 20261202170000)
# frozen_string_literal: true

class ChangePostalCodeToTextInUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    change_column :decidim_volunteering_user_additional_data, :postal_code, :text
  end
end
