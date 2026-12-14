# This migration comes from decidim_volunteering_plat (originally 20261203100000)
# frozen_string_literal: true

class ChangeBirthDateToTextInUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    change_column :decidim_volunteering_user_additional_data, :birth_date, :text
  end
end
