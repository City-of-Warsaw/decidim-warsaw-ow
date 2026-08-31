# frozen_string_literal: true

# This migration comes from decidim_volunteering_plat (originally 20260720100000)
class MigrateOfferRepositoryShareOptions < ActiveRecord::Migration[7.0]
  TABLES = %w[
    decidim_volunteering_offer_files
    decidim_volunteering_offer_catalogs
  ].freeze

  def up
    TABLES.each do |table|
      migrate_share_options(table)
    end
  end

  def down
    TABLES.each do |table|
      revert_share_options(table)
    end
  end

  private

  def migrate_share_options(table)
    execute <<~SQL.squish
      UPDATE #{table}
      SET share = jsonb_build_object(
        'share', 'narrow',
        'position_ids', COALESCE(share->'position_ids', '[]'::jsonb),
        'task_team_ids', COALESCE(share->'task_team_ids', '[]'::jsonb),
        'offer_tag_ids', COALESCE(share->'offer_tag_ids', '[]'::jsonb)
      )
      WHERE share->>'share' = 'position_share'
    SQL

    execute <<~SQL.squish
      UPDATE #{table}
      SET share = jsonb_build_object(
        'share', 'narrow',
        'position_ids', COALESCE(share->'position_ids', '[]'::jsonb),
        'task_team_ids', COALESCE(share->'task_team_ids', '[]'::jsonb),
        'offer_tag_ids', COALESCE(share->'offer_tag_ids', '[]'::jsonb)
      )
      WHERE share->>'share' = 'task_team_share'
    SQL

    execute <<~SQL.squish
      UPDATE #{table}
      SET share = share || jsonb_build_object(
        'position_ids', COALESCE(share->'position_ids', '[]'::jsonb),
        'task_team_ids', COALESCE(share->'task_team_ids', '[]'::jsonb),
        'offer_tag_ids', COALESCE(share->'offer_tag_ids', '[]'::jsonb)
      )
      WHERE share->>'share' IN ('none', 'all', 'narrow')
    SQL
  end

  def revert_share_options(table)
    execute <<~SQL.squish
      UPDATE #{table}
      SET share = jsonb_build_object(
        'share', 'position_share',
        'position_ids', COALESCE(share->'position_ids', '[]'::jsonb),
        'task_team_ids', '[]'::jsonb
      )
      WHERE share->>'share' = 'narrow'
        AND jsonb_array_length(COALESCE(share->'position_ids', '[]'::jsonb)) > 0
        AND jsonb_array_length(COALESCE(share->'task_team_ids', '[]'::jsonb)) = 0
        AND jsonb_array_length(COALESCE(share->'offer_tag_ids', '[]'::jsonb)) = 0
    SQL

    execute <<~SQL.squish
      UPDATE #{table}
      SET share = jsonb_build_object(
        'share', 'task_team_share',
        'position_ids', '[]'::jsonb,
        'task_team_ids', COALESCE(share->'task_team_ids', '[]'::jsonb)
      )
      WHERE share->>'share' = 'narrow'
        AND jsonb_array_length(COALESCE(share->'task_team_ids', '[]'::jsonb)) > 0
        AND jsonb_array_length(COALESCE(share->'position_ids', '[]'::jsonb)) = 0
        AND jsonb_array_length(COALESCE(share->'offer_tag_ids', '[]'::jsonb)) = 0
    SQL
  end
end
