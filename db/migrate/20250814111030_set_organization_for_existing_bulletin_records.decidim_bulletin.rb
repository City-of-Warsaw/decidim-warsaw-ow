# frozen_string_literal: true

# This migration comes from decidim_bulletin (originally 20250815000002)
class SetOrganizationForExistingBulletinRecords < ActiveRecord::Migration[7.0]
  def up
    # Get the first organization (assuming there's only one for now)
    first_organization = Decidim::Organization.first

    if first_organization.blank?
      say_info "No organization found. Skipping organization ID backfill for bulletin records."
      return
    end

    organization_id = first_organization.id
    say_info "Setting organization ID #{organization_id} for all bulletin records"

    # Update all existing records in each table
    update_table_records("decidim_bulletin_lists", organization_id)
    update_table_records("decidim_bulletin_campaigns", organization_id)
    update_table_records("decidim_bulletin_email_templates", organization_id)
    update_table_records("decidim_bulletin_email_servers", organization_id)
  end

  def down
    # No need to do anything in down migration as removing the columns would clear the data
    say_info "This migration is not reversible"
  end

  private

  def update_table_records(table_name, organization_id)
    return unless ActiveRecord::Base.connection.table_exists?(table_name)
    return unless column_exists?(table_name, :decidim_organization_id)

    # Count records that need to be updated
    count_query = <<-SQL.squish
      SELECT COUNT(*) FROM #{table_name} WHERE decidim_organization_id IS NULL
    SQL
    count_before = ActiveRecord::Base.connection.select_value(count_query)

    say_info "Found #{count_before} records in #{table_name} with NULL organization ID"

    # Update all records
    return unless count_before.to_i > 0

    execute(<<-SQL.squish)
        UPDATE #{table_name}
        SET decidim_organization_id = #{organization_id}
        WHERE decidim_organization_id IS NULL
    SQL

    say_info "Updated #{count_before} records in #{table_name}"
  end

  def say_info(message)
    if respond_to?(:say)
      say(message)
    else
      puts(message)
    end
  end
end
