class SetupHardcodedOfferCategories < ActiveRecord::Migration[7.0]
  def change
    # Define hardcoded categories with appropriate translations and weights
    categories_data = [
      {
        title: { "pl" => "Działania obywatelskie", "en" => "Civic Activities" },
        category_name: "civil_activities",
        weight: 1
      },
      {
        title: { "pl" => "Edukacja", "en" => "Education" },
        category_name: "education",
        weight: 2
      },
      {
        title: { "pl" => "Ekologia i zieleń", "en" => "Ecology and Green" },
        category_name: "ecology",
        weight: 3
      },
      {
        title: { "pl" => "Kultura", "en" => "Culture" },
        category_name: "culture",
        weight: 4
      },
      {
        title: { "pl" => "Nowe technologie", "en" => "New Technologies" },
        category_name: "new_technologies",
        weight: 5
      },
      {
        title: { "pl" => "Pomoc społeczna", "en" => "Social Aid" },
        category_name: "social_assistance",
        weight: 6
      },
      {
        title: { "pl" => "Sport", "en" => "Sport" },
        category_name: "sport",
        weight: 7
      },
      {
        title: { "pl" => "Zdrowie", "en" => "Health" },
        category_name: "health",
        weight: 8
      },
      {
        title: { "pl" => "Zwierzęta", "en" => "Animals" },
        category_name: "animals",
        weight: 9
      },
      {
        title: { "pl" => "Pozostałe działania", "en" => "Other Activities" },
        category_name: "other",
        weight: 10
      }
    ]

    # Use organization with ID = 1 (single organization in the system)
    organization_id = 1

    # First, get all existing categories for the organization
    existing_categories = execute(<<-SQL)
      SELECT id, title FROM decidim_volunteering_offer_categories 
      WHERE organization_id = #{organization_id}
    SQL

    # Track which categories we want to keep
    categories_to_keep = []

    # Process each hardcoded category
    categories_data.each do |category_data|
      title_json = category_data[:title].to_json
      escaped_title_json = title_json.gsub("'", "''")  # Escape single quotes for SQL

      # Check if category with matching titles already exists
      matching_category = existing_categories.find do |existing|
        existing_title = JSON.parse(existing["title"])
        existing_title["pl"] == category_data[:title]["pl"]
      end

      if matching_category
        # Update existing category with new weight and category_name
        categories_to_keep << matching_category["id"].to_i
        execute(<<-SQL)
          UPDATE decidim_volunteering_offer_categories 
          SET weight = #{category_data[:weight]}, 
              category_name = '#{category_data[:category_name]}',
              updated_at = NOW()
          WHERE id = #{matching_category["id"]}
        SQL
      else
        # Insert new category
        result = execute(<<-SQL)
          INSERT INTO decidim_volunteering_offer_categories 
          (organization_id, title, category_name, weight, created_at, updated_at)
          VALUES (
            #{organization_id},
            '#{escaped_title_json}',
            '#{category_data[:category_name]}',
            #{category_data[:weight]},
            NOW(),
            NOW()
          )
          RETURNING id
        SQL
        categories_to_keep << result.first["id"].to_i
      end
    end

    # Find categories that should be removed (not in our hardcoded list)
    categories_to_remove = existing_categories.map { |cat| cat["id"].to_i } - categories_to_keep

    if categories_to_remove.any?
      # Find offers that will lose all their categories
      offers_losing_all_categories = execute(<<-SQL)
        SELECT DISTINCT offer_id FROM (
          SELECT decidim_volunteering_offer_id as offer_id,
                 COUNT(*) as total_categories,
                 COUNT(CASE WHEN decidim_volunteering_offer_category_id IN (#{categories_to_remove.join(',')}) THEN 1 END) as categories_to_remove
          FROM decidim_volunteering_offers_categories 
          WHERE decidim_volunteering_offer_id IS NOT NULL
          GROUP BY decidim_volunteering_offer_id
        ) AS category_counts
        WHERE total_categories = categories_to_remove
      SQL

      # Get the "Other Activities" category ID
      other_activities_result = execute(<<-SQL)
        SELECT id FROM decidim_volunteering_offer_categories 
        WHERE organization_id = #{organization_id} 
        AND category_name = 'other'
        LIMIT 1
      SQL

      if other_activities_result.ntuples > 0
        other_activities_id = other_activities_result.first["id"]

        # Assign "Other Activities" category to offers that will lose all categories
        offers_losing_all_categories.each do |offer|
          offer_id = offer["offer_id"]

          # Check if this offer already has "Other Activities" category
          existing_relation = execute(<<-SQL)
            SELECT 1 FROM decidim_volunteering_offers_categories 
            WHERE decidim_volunteering_offer_id = #{offer_id} 
            AND decidim_volunteering_offer_category_id = #{other_activities_id}
          SQL

          if existing_relation.ntuples == 0
            execute(<<-SQL)
              INSERT INTO decidim_volunteering_offers_categories 
              (decidim_volunteering_offer_id, decidim_volunteering_offer_category_id)
              VALUES (#{offer_id}, #{other_activities_id})
            SQL
          end
        end
      end

      # Remove associations with categories that are being deleted
      execute(<<-SQL)
        DELETE FROM decidim_volunteering_offers_categories 
        WHERE decidim_volunteering_offer_category_id IN (#{categories_to_remove.join(',')})
      SQL

      # Remove the unwanted categories
      execute(<<-SQL)
        DELETE FROM decidim_volunteering_offer_categories 
        WHERE id IN (#{categories_to_remove.join(',')})
      SQL
    end
  end
end
