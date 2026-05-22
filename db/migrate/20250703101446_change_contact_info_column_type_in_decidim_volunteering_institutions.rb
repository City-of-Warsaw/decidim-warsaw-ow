# frozen_string_literal: true

class ChangeContactInfoColumnTypeInDecidimVolunteeringInstitutions < ActiveRecord::Migration[7.0]
  def up
    convert_hash_to_json_format(:contact_additional_info)

    
    change_column :decidim_volunteering_institutions, :contact_additional_info, :jsonb,
                  default: {},
                  using: "CASE 
                    WHEN contact_additional_info IS NULL OR contact_additional_info = '' THEN '{}'
                    ELSE contact_additional_info::jsonb
                  END"
  end

  def down
    # Revert columns from jsonb back to string
    change_column :decidim_volunteering_institutions, :contact_additional_info, :string,
                  using: "contact_additional_info::text"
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
