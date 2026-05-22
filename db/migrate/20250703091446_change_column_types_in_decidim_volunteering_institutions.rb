# frozen_string_literal: true

class ChangeColumnTypesInDecidimVolunteeringInstitutions < ActiveRecord::Migration[7.0]
  def up
    # First, convert Ruby hash syntax to JSON format for all string columns
    convert_hash_to_json_format(:description)
    convert_hash_to_json_format(:faq_about_us)
    convert_hash_to_json_format(:faq_mission_values)
    convert_hash_to_json_format(:faq_volunteers_role)
    convert_hash_to_json_format(:faq_what_makes_us_unique)
    convert_hash_to_json_format(:faq_volunteers_support)
    
    # Then change column types to jsonb
    change_column :decidim_volunteering_institutions, :description, :jsonb, 
                  default: {},
                  using: "CASE 
                    WHEN description IS NULL OR description = '' THEN '{}' 
                    ELSE description::jsonb
                  END"
    
    change_column :decidim_volunteering_institutions, :faq_about_us, :jsonb,
                  default: {},
                  using: "CASE 
                    WHEN faq_about_us IS NULL OR faq_about_us = '' THEN '{}' 
                    ELSE faq_about_us::jsonb
                  END"
    
    change_column :decidim_volunteering_institutions, :faq_mission_values, :jsonb,
                  default: {},
                  using: "CASE 
                    WHEN faq_mission_values IS NULL OR faq_mission_values = '' THEN '{}' 
                    ELSE faq_mission_values::jsonb
                  END"
    
    change_column :decidim_volunteering_institutions, :faq_volunteers_role, :jsonb,
                  default: {},
                  using: "CASE 
                    WHEN faq_volunteers_role IS NULL OR faq_volunteers_role = '' THEN '{}' 
                    ELSE faq_volunteers_role::jsonb
                  END"
    
    change_column :decidim_volunteering_institutions, :faq_what_makes_us_unique, :jsonb,
                  default: {},
                  using: "CASE 
                    WHEN faq_what_makes_us_unique IS NULL OR faq_what_makes_us_unique = '' THEN '{}' 
                    ELSE faq_what_makes_us_unique::jsonb
                  END"
    
    change_column :decidim_volunteering_institutions, :faq_volunteers_support, :jsonb,
                  default: {},
                  using: "CASE 
                    WHEN faq_volunteers_support IS NULL OR faq_volunteers_support = '' THEN '{}' 
                    ELSE faq_volunteers_support::jsonb
                  END"
  end

  def down
    # Revert columns from jsonb back to string
    change_column :decidim_volunteering_institutions, :description, :string,
                  using: "description::text"
    
    change_column :decidim_volunteering_institutions, :faq_about_us, :string,
                  using: "faq_about_us::text"
    
    change_column :decidim_volunteering_institutions, :faq_mission_values, :string,
                  using: "faq_mission_values::text"
    
    change_column :decidim_volunteering_institutions, :faq_volunteers_role, :string,
                  using: "faq_volunteers_role::text"
    
    change_column :decidim_volunteering_institutions, :faq_what_makes_us_unique, :string,
                  using: "faq_what_makes_us_unique::text"
    
    change_column :decidim_volunteering_institutions, :faq_volunteers_support, :string,
                  using: "faq_volunteers_support::text"
  end

  private

  def convert_hash_to_json_format(column_name)
    execute <<~SQL
      UPDATE decidim_volunteering_institutions 
      SET #{column_name} = CASE 
        WHEN #{column_name} IS NULL OR #{column_name} = '' THEN '{}'
        WHEN #{column_name} LIKE '%=>%' THEN
          REPLACE(
            REPLACE(
              REPLACE(#{column_name}, '"=>"', '":"'),
              '{"', '{"'),
            '"}', '"}')
        ELSE #{column_name}
      END
      WHERE #{column_name} IS NOT NULL AND #{column_name} != ''
    SQL
  end
end
