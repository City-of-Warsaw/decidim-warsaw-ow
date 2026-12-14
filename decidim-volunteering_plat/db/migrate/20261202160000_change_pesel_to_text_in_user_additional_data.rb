# frozen_string_literal: true

class ChangePeselToTextInUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    change_column :decidim_volunteering_user_additional_data, :pesel, :text
  end
end
