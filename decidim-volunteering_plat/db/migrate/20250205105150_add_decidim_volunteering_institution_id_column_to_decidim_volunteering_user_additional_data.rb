class AddDecidimVolunteeringInstitutionIdColumnToDecidimVolunteeringUserAdditionalData < ActiveRecord::Migration[7.0]
  def change
    add_reference :decidim_volunteering_user_additional_data, :volunteering_institution,
                  foreign_key: { to_table: :decidim_volunteering_institutions },
                  index: { name: "index_volunteering_institution_id_on_user_additional_data" }
  end
end
