class CreateDecidimVolunteeringUserAdditionalDataGuardianConsent < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_user_additional_data, :guardian_consent_confirmation_date, :datetime, null: true
    add_column :decidim_volunteering_user_additional_data, :guardian_consent_confirmation_sent, :datetime, null: true
    add_column :decidim_volunteering_user_additional_data, :guardian_consent_confirmation_token, :string, null: false
    add_column :decidim_volunteering_user_additional_data, :guardian_consent_email, :string, null: true
  end
end
