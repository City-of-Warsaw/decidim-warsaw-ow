class CreateDecidimApplicationAnswer < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_application_answers do |t|
      t.references :decidim_volunteering_offer_applications, 
                   null: false, 
                   foreign_key: true,
                   index: { name: 'index_application_answers_on_volunteering_offer_app_id' }
      t.references :decidim_forms_answer, null: false, foreign_key: true, index: { name: 'index_application_answers_on_forms_answer_id' }
      t.timestamps
    end
  end
end
