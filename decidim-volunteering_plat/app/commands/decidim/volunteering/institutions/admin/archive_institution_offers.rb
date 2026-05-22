# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        # Command to archive all offers of an institution before its deletion
        class ArchiveInstitutionOffers < Decidim::Command
          def initialize(institution, user)
            @institution = institution
            @user = user
          end

          def call
            return broadcast(:invalid, :no_institution) unless @institution

            ActiveRecord::Base.transaction do
              archive_all_offers
              broadcast(:ok, archived_offers_count: @archived_count, failed_offers_count: @failed_count)
            end
          rescue => e
            Rails.logger.error "Failed to archive institution offers: #{e.message}"
            broadcast(:invalid, :transaction_failed)
          end

          private

          def archive_all_offers
            @archived_count = 0
            @failed_count = 0
            
            # Find all offers that can be archived (not already archived or deleted)
            archivable_offers = @institution.offers.where.not(status: ['archived', 'deleted'])
            
            Rails.logger.info "Starting to archive #{archivable_offers.count} offers for institution #{@institution.id}"
            
            archivable_offers.find_each do |offer|
              archive_single_offer(offer)
            end
            
            Rails.logger.info "Finished archiving offers for institution #{@institution.id}: #{@archived_count} archived, #{@failed_count} failed"
          end

          def archive_single_offer(offer)
            audit_user = find_audit_user_for_offer(offer)
            
            Decidim::Volunteering::Offers::Admin::ArchiveOffer.call(offer, audit_user) do
              on(:ok) do
                Rails.logger.info "Successfully archived offer #{offer.id} during institution cleanup"
                @archived_count += 1
              end
              
              on(:invalid) do |reason|
                Rails.logger.warn "Could not archive offer #{offer.id}: #{reason}"
                @failed_count += 1
                # Continue with other offers even if one fails to archive
              end
            end
          rescue => e
            Rails.logger.error "Error archiving offer #{offer.id}: #{e.message}"
            @failed_count += 1
            # Continue with other offers even if one fails
          end

          def find_audit_user_for_offer(offer)
            # Try to find an admin user from the same organization
            admin_user = @institution.organization.users.where(admin: true, deleted_at: nil).first
            
            if admin_user
              admin_user
            else
              # Fallback to the provided user (even if soft deleted, for audit trail)
              Rails.logger.warn "No admin user found for organization #{@institution.organization.id}, using provided user for audit trail"
              @user
            end
          end
        end
      end
    end
  end
end
