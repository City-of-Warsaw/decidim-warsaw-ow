# This migration comes from decidim_volunteering_plat (originally 20261202160000)
# frozen_string_literal: true

class ChangePeselToTextInUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    change_column :decidim_volunteering_user_additional_data, :pesel, :text
  end
end
