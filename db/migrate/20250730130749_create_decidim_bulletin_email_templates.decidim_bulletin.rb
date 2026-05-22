# This migration comes from decidim_bulletin (originally 20250722211125)
class CreateDecidimBulletinEmailTemplates < ActiveRecord::Migration[7.0]
    def change
      create_table :decidim_bulletin_email_templates do |t|
        t.string :name
        t.string :html_content

        t.index ["name"], name: "index_decidim_bulletin_email_template_on_name", unique: true
      end
    end
  end
  