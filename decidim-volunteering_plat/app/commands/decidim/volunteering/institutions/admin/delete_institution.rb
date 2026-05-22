# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        # Command to soft delete an institution when it has no more active organizers
        class DeleteInstitution < Decidim::Command
          def initialize(institution, user, force: false)
            @institution = institution
            @user = user
            @force = force
          end

          # Non-terminal offer statuses that should be archived when the institution is deleted.
          # Terminal statuses (archived, deleted, expired) are left unchanged.
          ARCHIVABLE_OFFER_STATUSES = %w[
            active
            changes_required
            published_changes_required
            published_verifying
            verifying
            expired
          ].freeze

          # Temporary/draft offer statuses that should be hard-deleted when the institution is deleted.
          DELETABLE_OFFER_STATUSES = %w[
            draft
            revision
          ].freeze

          def call
            return broadcast(:invalid, :no_institution) unless @institution
            return broadcast(:invalid, :cannot_be_deleted) unless @force || @institution.can_be_deleted?

            ActiveRecord::Base.transaction do
              detach_organizers if @force
              archive_institution_offers
              soft_delete_institution_data

              broadcast(:ok, { institution_id: @institution.id })
            end
          rescue => e
            Rails.logger.error "Failed to soft delete institution #{@institution.id}: #{e.message}"
            broadcast(:invalid, :transaction_failed)
          end

          private

          def detach_organizers
            return unless @force

            Rails.logger.info "Force mode: Detaching organizers from institution #{@institution.id}"

            # Store institution name before anonymization for notifications
            @institution_name_for_notification = @institution.name

            # Find all organizers connected to this institution
            organizers = @institution.organizers

            organizers.each do |organizer|
              # Remove the institution association
              organizer.update!(volunteering_institution_id: nil)

              # Send notification to each detached organizer
              send_detachment_notification(organizer.user)

              Rails.logger.info "Detached organizer #{organizer.id} from institution #{@institution.id}"
            end

            Rails.logger.info "Successfully detached #{organizers.count} organizers from institution #{@institution.id}"
          end

          def send_detachment_notification(user)
            return unless user.present? && @institution.present?

            # Create only system notification without email
            event = Decidim::Volunteering::Institutions::Admin::OrganizerDetachedEvent.new(
              resource: user.organization,
              event_name: "decidim.events.volunteering.institutions.organizer_detached",
              user: user,
              extra: {
                institution_id: @institution.id,
                institution_name: @institution_name_for_notification || @institution.name
              }
            )

            Decidim::Notification.create!(
              user: user,
              resource: user.organization,
              event_name: "decidim.events.volunteering.institutions.organizer_detached",
              event_class: "Decidim::Volunteering::Institutions::Admin::OrganizerDetachedEvent",
              extra: {
                institution_id: @institution.id,
                institution_name: @institution_name_for_notification || @institution.name
              }
            )
          end

          def archive_institution_offers
            offers_to_archive = @institution.offers.where(status: ARCHIVABLE_OFFER_STATUSES)
            archived_count = offers_to_archive.count
            offers_to_archive.update_all(status: "archived", updated_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
            Rails.logger.info "Archived #{archived_count} offers for institution #{@institution.id} due to institution deletion" if archived_count.positive?

            offers_to_delete = @institution.offers.where(status: DELETABLE_OFFER_STATUSES)
            deleted_count = offers_to_delete.count
            offers_to_delete.destroy_all
            Rails.logger.info "Deleted #{deleted_count} draft/revision offers for institution #{@institution.id} due to institution deletion" if deleted_count.positive?
          end

          def soft_delete_institution_data
            Rails.logger.info "Soft deleting and anonymizing institution #{@institution.id}"

            # Purge logo before updating other fields (requires the record to exist)
            @institution.logo.purge if @institution.logo.attached?

            # Use update_columns to bypass validations (regon validation would fail with empty value)
            # This is safe because we're anonymizing a deleted institution
            @institution.update_columns(
              # Anonymize all GUS data
              nip: "",
              krs: "",
              regon: "",
              legal_form: "",

              # Anonymize address data (from GUS)
              street_name: "",
              building_no: "",
              apartment_no: "",
              postal_code: "",
              city: "",

              # Anonymize contact data
              email: "",
              phone_number: "",
              contact_email: "",
              contact_phone: "",
              contact_additional_info: {},

              # Anonymize identifying data
              name: "",
              short_name: "",
              description: {},

              # Anonymize promotional data
              website: "",
              video: "",
              social_media: {},

              # Anonymize FAQ data
              faq_about_us: {},
              faq_mission_values: {},
              faq_volunteers_role: {},
              faq_what_makes_us_unique: {},
              faq_volunteers_support: {},

              # Set deletion status, timestamp and verifier (for audit)
              status: 'deleted',
              deleted_at: Time.current,
              verifier_id: @user.id,
              updated_at: Time.current
            )

            # Delete invitations (they can be safely deleted)
            @institution.invitations.destroy_all

            # Nullify institution FK on any remaining organizer records.
            # In the normal (non-force) path all active organizers have already
            # cleared their volunteering_institution_id when they deleted their accounts,
            # but soft-deleted users removed through other admin paths may still reference
            # this institution. update_all bypasses callbacks intentionally here - we only
            # need the FK pointer gone, not the full detach flow with notifications.
            remaining_refs = @institution.organizers.count
            if remaining_refs.positive?
              Rails.logger.warn "Institution #{@institution.id} still has #{remaining_refs} organizer reference(s) during deletion - nullifying them"
              @institution.organizers.update_all(volunteering_institution_id: nil) # rubocop:disable Rails/SkipsModelValidations
            end

            Rails.logger.info "Successfully anonymized and soft deleted institution #{@institution.id}"
          end
        end
      end
    end
  end
end
