# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic that updates an offer.
        class UpdateOffer < Decidim::Command
          include ::Decidim::MultipleAttachmentsMethods
          include ::Decidim::GalleryMethods
          include ActsAsOfferCrud
          include Decidim::Volunteering::Forms::RegistrationFormCreator

          delegate :current_user, to: :form

          # Public: Initializes the command.
          #
          # form - A form object with the params.
          # offer - main offer
          # questionnaire_form - updated version of the questionnaire form
          def initialize(form, offer, questionnaire_form)
            @form = form

            # If offer is already a revision offer, use it directly
            if offer.status_revision?
              @main_offer = offer.parent_offer
              @offer = offer
            else
              @main_offer = offer
              # For draft offers that were never published, edit main offer directly
              # For published offers, create revision to preserve published version
              @offer = should_create_revision_for_offer?(offer) ? find_or_create_revision_offer(offer) : offer
            end

            @questionnaire = @offer.questionnaire
            @questionnaire_form = questionnaire_form
            @attached_to = @offer
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form was not valid and we could not proceed.
          #
          # Returns nothing.
          def call
            set_questionnaire_base_fields
            # Only set volunteer_age from existing offer if it's not provided in the form
            # This preserves the value when editing published offers
            form.volunteer_age ||= offer.volunteer_age if offer.persisted?
            return broadcast(:invalid) if form.invalid?
            # Only validate questionnaire if it's editable and offer hasn't been published yet
            # Questionnaire can only be edited before first publication
            should_validate_questionnaire = @questionnaire&.questions_editable? && !offer_was_published?
            return broadcast(:invalid) if should_validate_questionnaire && @questionnaire_form.invalid?
            return broadcast(:invalid, :institution_not_verified) unless institution_can_create_offers?

            transaction do
              if process_attachments?
                build_attachments
                return broadcast(:invalid) if attachments_invalid?
              end

              if process_gallery?
                build_gallery
                return broadcast(:invalid) if gallery_invalid?
              end

              update_offer
              update_tasks(offer)
              update_additional_requirements(offer)
              update_positions(offer) if offer.positions_enabled && !main_offer.status_active?
              update_extra_benefits(offer)

              update_categories

              photo_cleanup!
              document_cleanup!
              create_attachments if process_attachments?

              create_gallery if process_gallery?

              process_registration_questionnaire

              update_main_offer_status
            end

            broadcast(:ok, offer)
          end

          def questionnaire_for = offer

          private

          attr_reader :form, :offer, :main_offer, :attachment, :gallery

          def copy_offer_attachments
            form.documents.each { |document| copy_attachment(document, @offer) }
          end

          def copy_offer_gallery
            form.photos.each { |photo| copy_attachment(photo, @offer) }
          end

          def find_or_create_revision_offer(main_offer)
            revision_offer = main_offer.drafts.find_by(status: 'revision')
            return revision_offer if revision_offer

            create_revision_offer(main_offer)
          end

          def create_revision_offer(main_offer)
            # Ensure main offer doesn't have parent_id set to its own id
            if main_offer.decidim_volunteering_offer_parent_id == main_offer.id
              main_offer.update_column(:decidim_volunteering_offer_parent_id, nil)
            end

            # Copy main offer attributes but with revision status and proper parent_id
            revision_attributes = main_offer.attributes.except(
              'id', 'created_at', 'updated_at', 'decidim_volunteering_offer_parent_id', 'legacy_id'
            ).merge(
              'decidim_volunteering_offer_parent_id' => main_offer.id,
              'status' => 'revision'
            )

            revision_offer = Decidim::Volunteering::Offer.create!(revision_attributes)

            # Copy associated records from main offer
            copy_associated_records(main_offer, revision_offer)

            revision_offer
          end

          def copy_associated_records(source_offer, target_offer)
            # Copy tasks
            source_offer.tasks.each do |task|
              target_offer.tasks.create!(task.attributes.except('id', 'decidim_volunteering_offer_id'))
            end

            # Copy positions
            source_offer.positions.each do |position|
              target_offer.positions.create!(position.attributes.except('id', 'decidim_volunteering_offer_id'))
            end

            # Copy additional requirements
            source_offer.additional_requirements.each do |req|
              target_offer.additional_requirements.create!(req.attributes.except('id', 'decidim_volunteering_offer_id'))
            end

            # Copy extra benefits
            source_offer.extra_benefits.each do |benefit|
              target_offer.extra_benefits.create!(benefit.attributes.except('id', 'decidim_volunteering_offer_id'))
            end

            # Copy categories
            target_offer.categories = source_offer.categories

            # Copy attachments safely - only during initial revision creation
            if target_offer.attachments.empty?
              source_offer.attachments.each do |attachment|
                copy_attachment_safely(attachment, target_offer)
              end
            end

            # Copy offer tags
            if source_offer.respond_to?(:offer_tags)
              source_offer.offer_tags.each do |tag|
                target_offer.offer_tags.create!(tag.attributes.except('id', 'decidim_volunteering_offer_id'))
              end
            end

            # Copy questionnaire if exists using service
            if source_offer.questionnaire
              new_questionnaire = Decidim::Volunteering::QuestionnaireClonerService.new(
                source_offer.questionnaire,
                target_offer
              ).call

              # Assign questionnaire to target offer
              target_offer.update!(questionnaire: new_questionnaire)
            end
          end

          def copy_attachment(resource, target_offer)
            return unless resource&.file&.attached?
            return if resource.attached_to == target_offer # Prevent copying to the same target

            begin
              # Create new attachment with basic attributes
              attachment_attributes = resource.attributes.except(
                'id', 'created_at', 'updated_at', 'attached_to_id', 'attached_to_type'
              )

              new_attachment = Decidim::Attachment.new(attachment_attributes)
              new_attachment.attached_to = target_offer

              # Copy the file by creating a new blob from the original
              if resource.file.blob.present?
                new_attachment.file.attach(
                  io: StringIO.new(resource.file.blob.download),
                  filename: resource.file.blob.filename,
                  content_type: resource.file.blob.content_type
                )
              end

              new_attachment.save!
            rescue => e
              Rails.logger.error("Failed to copy attachment: #{e.message}")
              Rails.logger.error(e.backtrace.join("\n"))
              # Don't raise the error to prevent infinite loops
            end
          end

          def copy_attachment_safely(source_attachment, target_offer)
            return unless source_attachment&.file&.attached?
            return if source_attachment.attached_to == target_offer

            begin
              # Create attachment without triggering callbacks that cause weight updates
              attachment_attributes = source_attachment.attributes.except(
                'id', 'created_at', 'updated_at', 'attached_to_id', 'attached_to_type', 'weight'
              )

              new_attachment = Decidim::Attachment.new(attachment_attributes)
              new_attachment.attached_to = target_offer
              new_attachment.weight = source_attachment.weight

              # Attach the same blob without downloading/re-uploading
              new_attachment.file.attach(source_attachment.file.blob)

              # Save without triggering weight recalculation
              new_attachment.save!(validate: false)
            rescue => e
              Rails.logger.error("Failed to copy attachment safely: #{e.message}")
            end
          end

          def update_offer
            # For revision offers: update with form data but keep revision status
            # For draft offers: update with form data and change status to verifying
            if offer.status_revision?
              attributes_to_update = attributes.except(:status)
              Decidim.traceability.update!(offer, current_user, attributes_to_update)
            else
              # Direct update for draft offers - change status to verifying
              Decidim.traceability.update!(offer, current_user, attributes)
            end
          end

          def update_categories
            offer.categories = Decidim::Volunteering::Offers::Category.where(id: form.categories)
          end

          def attributes
            # For revision offers: keep revision status
            # For draft offers: change to verifying status
            status = offer.status_revision? ? 'revision' : 'verifying'
            
            # Don't include parent_offer when updating draft -> verifying
            # parent_offer should only be set when creating revision offers
            offer_attributes_from_form.except(:parent_offer).merge(
              institution: @offer.institution,
              status: status,
              decidim_volunteering_offer_parent_id: offer.decidim_volunteering_offer_parent_id
            )
          end

          def update_tasks(offer)
            tasks = []

            form.tasks_to_persist.each do |task|
              task_object = Decidim::Volunteering::Task.new(
                offer:,
                title: task.title
              )
              tasks << task_object
            end

            offer.tasks = tasks
            offer.save!
          end

          def update_additional_requirements(offer)
            additional_requirements = []

            form.additional_requirements_to_persist.each do |additional_requirement|
              add_req_object = Decidim::Volunteering::AdditionalRequirement.new(
                offer:,
                title: additional_requirement.title
              )
              additional_requirements << add_req_object
            end

            offer.additional_requirements = additional_requirements
            offer.save!
          end

          def update_positions(offer)
            positions = []
            form.positions_to_persist.each do |position|
              position_obj = Decidim::Volunteering::Position.new(
                offer:,
                title: position.title,
                description: position.description
              )

              positions << position_obj
            end

            offer.positions = positions
            offer.save!
          end

          def update_extra_benefits(offer)
            extra_benefits = []

            form.extra_benefits_to_persist.each do |extra_benefit|
              extra_benefit_obj = Decidim::Volunteering::Benefit.new(
                offer:,
                title: extra_benefit.title
              )

              extra_benefits << extra_benefit_obj
            end

            offer.extra_benefits = extra_benefits
            offer.save!
          end

          def update_main_offer_status
            return unless main_offer
            
            # If we're editing main offer directly (not a revision), status is already updated
            # Only update main offer status when working with a revision
            return if offer == main_offer

            previous_status = main_offer.status

            # Determine new status based on current main offer status
            new_status = case main_offer.status
                         when 'draft'
                           'verifying' # Draft being submitted for verification
                         when 'changes_required'
                           'verifying'
                         when 'published_changes_required'
                           'published_verifying'
                         when 'verifying'
                           'verifying' # Keep the same status when editing during verification
                         when 'published_verifying'
                           'published_verifying' # Keep the same status when editing during verification
                         when 'active'
                           'published_verifying' # If active offer is edited, it needs re-verification
                         when 'expired'
                           'verifying'
                         else
                           return # No status change needed for other statuses
                         end

            main_offer.update_column(:status, new_status)

            # Notify admins if status changed to verifying or published_verifying
            if previous_status != new_status && (new_status == 'verifying' || new_status == 'published_verifying')
              notify_admins_about_updated_offer(main_offer)
            end
          end

          # Override attachment methods to ensure they work with revision offer
          def build_attachments
            # WUM-2844: Decidim 0.32 attachments_invalid? reads @attachments (0.29 read @documents).
            @attachments = []

            # Get IDs that are already preserved from form.documents to avoid duplicates
            preserved_main_offer_ids = @form.documents.map { |doc|
              doc.is_a?(Hash) ? doc[:id] : doc&.id
            }.compact

            # Process new documents from add_documents
            add_documents_array = @form.add_documents.is_a?(Hash) ? @form.add_documents.values.compact_blank : @form.add_documents.compact_blank
            add_documents_array.each do |attachment|
              next if attachment.blank?

              # Skip if this attachment is already in form.documents (already preserved)
              attachment_id = attachment.is_a?(Hash) ? attachment[:id] : attachment&.id
              next if attachment_id && preserved_main_offer_ids.include?(attachment_id)

              # Additional safety checks
              signed_id = signed_id_for(attachment)
              next if signed_id.blank?
              # The form resends kept documents as new uploads; the offer already has them (same blob), so only
              # their title is updated, as Decidim's update_attachment_title_for does.
              kept = offer.documents.find { |document| document.file.blob&.signed_id == signed_id }
              next kept.update!(title: title_for(attachment)) if kept

              begin
                @attachments << Decidim::Attachment.new(
                  title: title_for(attachment),
                  attached_to: offer,
                  file: signed_id,
                  content_type: content_type_for(attachment)
                )
              rescue => e
                Rails.logger.error("Failed to create attachment from add_documents: #{e.message}")
                next
              end
            end
          end

          def process_attachments?
            # Process attachments if we have new documents to add
            @form.add_documents.compact_blank.any?
          end

          def create_attachments
            @attachments.each(&:save!) if @attachments.present?
          end

          # Override document_cleanup! to handle revision offers properly
          def document_cleanup!(include_all_attachments: false)
            documents = include_all_attachments ? offer.attachments.with_attached_file : offer.documents

            # Check for document management signals
            # The user is managing documents if:
            # 1. remove_documents parameter is present (user interacted with documents)
            # 2. form.documents is present (explicit documents specified)
            # 3. add_documents is present (documents to add/keep specified)
            has_remove_documents_flag = @form.context[:remove_documents].present?
            has_add_documents_management = @form.respond_to?(:add_documents) && @form.add_documents.present?
            has_explicit_document_management = @form.documents.present?

            user_is_managing_documents = has_remove_documents_flag || has_explicit_document_management || has_add_documents_management

            # Only clean up documents if user is actually managing them
            if user_is_managing_documents
              # For revision offers, we need to match by title since IDs change during copy
              # Collect titles of documents to keep
              titles_to_keep = []

              # From form.documents (current documents in revision)
              @form.documents.compact.each do |document|
                if document.respond_to?(:title) && document.title.present?
                  doc_title = document.title.is_a?(Hash) ? document.title.values.first : document.title
                  titles_to_keep << doc_title

                end
              end

              # From form.add_documents (documents to keep from original offer)
              if has_add_documents_management && @form.add_documents.present?
                add_documents_array = @form.add_documents.is_a?(Hash) ? @form.add_documents.values.compact : @form.add_documents.compact
                add_documents_array.each do |doc_data|
                  if doc_data.is_a?(Hash)
                    title = doc_data[:title] || doc_data["title"]
                    if title.present?
                      titles_to_keep << title

                    end
                  end
                end
              end

              deleted_count = 0
              preserved_count = 0

              # Check each document in the current offer (revision) against titles to keep
              documents.each do |document|
                doc_title = document.title.is_a?(Hash) ? document.title.values.first : document.title

                if titles_to_keep.include?(doc_title)
                  preserved_count += 1
                else
                  begin
                    document.destroy!
                    deleted_count += 1
                  rescue => e
                    Rails.logger.error "Failed to delete document ID #{document.id}: #{e.message}"
                  end
                end
              end
            end

            offer.reload
            offer.instance_variable_set(:@documents, nil)
          end

          # Override gallery methods to ensure they work with revision offer
          def build_gallery
            @photos = []
            @gallery = @photos # Initialize @gallery for compatibility with parent module

            # Process new photos from add_photos (if available)
            if @form.respond_to?(:add_photos) && @form.add_photos.present?
              add_photos_array = @form.add_photos.is_a?(Hash) ? @form.add_photos.values.compact_blank : @form.add_photos.compact_blank
              add_photos_array.each do |photo|
                process_single_photo(photo, "add_photos")
              end
            end
          end

          def process_single_photo(photo, source)
            return if photo.blank?

            # Check if this is an existing photo (has id but no signed_id/file)
            if photo.is_a?(Hash)
              photo_id = photo[:id] || photo["id"]
              signed_id = photo[:signed_id] || photo["signed_id"] || photo[:file] || photo["file"]
            else
              photo_id = photo.respond_to?(:id) ? photo.id : nil
              signed_id = photo.respond_to?(:signed_id) ? photo.signed_id : nil
              signed_id ||= photo.respond_to?(:file) ? photo.file : nil
            end

            if photo_id.present? && signed_id.blank?

              return
            end

            # The form resends kept photos as new uploads; the offer already has them (same blob): update the title only.
            kept = offer.photos.find { |existing| existing.file.blob&.signed_id == signed_id }
            return kept.update!(title: extract_title_from_photo(photo)) if kept

            # This is a new photo with signed_id or file
            if signed_id.present?
              begin

                new_photo = Decidim::Attachment.new(
                  title: extract_title_from_photo(photo),
                  attached_to: offer,
                  file: signed_id,
                  content_type: extract_content_type_from_photo(photo)
                )
                @photos << new_photo
                # Note: @gallery points to @photos, so no need to add twice

              rescue => e
                Rails.logger.error("Failed to create photo from #{source}: #{e.message}")
                Rails.logger.error("Photo data: #{photo.inspect}")
                Rails.logger.error("Backtrace: #{e.backtrace.first(5).join('\n')}")
              end
            else

            end
          end

          def process_gallery?
            # Process gallery ONLY if we have new photos to add via add_photos
            # Don't process for existing photos - they should be preserved automatically
            has_add_photos = @form.try(:add_photos)&.compact_blank&.any? { |photo|
              # Only count photos with signed_id as truly new photos that need processing
              if photo.is_a?(Hash)
                signed_id = photo[:signed_id] || photo["signed_id"] || photo[:file] || photo["file"]
              else
                signed_id = photo.respond_to?(:signed_id) ? photo.signed_id : nil
                signed_id ||= photo.respond_to?(:file) ? photo.file : nil
              end

              # Skip existing photos (have id but no signed_id/file)
              photo_id = photo.is_a?(Hash) ? (photo[:id] || photo["id"]) : (photo.respond_to?(:id) ? photo.id : nil)
              if photo_id.present? && signed_id.blank?

                next false
              end

              signed_id.present?
            }

            has_add_photos
          end

          def create_gallery

            if @photos.present?
              @photos.each_with_index do |photo, index|

                begin
                  photo.save!

                rescue => e
                  Rails.logger.error("Failed to save photo #{index + 1}: #{e.message}")
                  Rails.logger.error("Photo: #{photo.inspect}")
                  Rails.logger.error("Errors: #{photo.errors.full_messages}")
                end
              end
            else
            end
          end

          # Override photo_cleanup! to handle revision offers properly
          def photo_cleanup!(include_all_attachments: false)
            photos = include_all_attachments ? offer.attachments.with_attached_file : offer.photos

            # Check for photo management signals
            # The user is managing photos if:
            # 1. remove_photos parameter is present (user interacted with photo gallery)
            # 2. form.photos is present (explicit photos specified)
            # 3. add_photos is present (photos to add/keep specified)
            has_remove_photos_flag = form.context[:remove_photos].present?
            has_add_photos_management = form.respond_to?(:add_photos) && form.add_photos.present?
            has_explicit_photo_management = form.photos.present?

            user_is_managing_photos = has_remove_photos_flag || has_explicit_photo_management || has_add_photos_management

            # Only clean up photos if user is actually managing them
            if user_is_managing_photos
              # For revision offers, we need to match by title since IDs change during copy
              # Collect titles of photos to keep
              titles_to_keep = []

              # From form.photos (current photos in revision)
              form.photos.compact.each do |photo|
                if photo.respond_to?(:title) && photo.title.present?
                  photo_title = photo.title.is_a?(Hash) ? photo.title.values.first : photo.title
                  titles_to_keep << photo_title

                end
              end

              # From form.add_photos (photos to keep from original offer)
              if has_add_photos_management && form.add_photos.present?
                add_photos_array = form.add_photos.is_a?(Hash) ? form.add_photos.values.compact : form.add_photos.compact
                add_photos_array.each do |photo_data|
                  if photo_data.is_a?(Hash)
                    title = photo_data[:title] || photo_data["title"]
                    if title.present?
                      titles_to_keep << title

                    end
                  end
                end
              end

              photos_to_delete = []
              photos_to_preserve = []

              # Check each photo in the current offer (revision) against titles to keep
              photos.each do |photo|
                photo_title = photo.title.is_a?(Hash) ? photo.title.values.first : photo.title

                if titles_to_keep.include?(photo_title)
                  photos_to_preserve << photo

                else
                  photos_to_delete << photo

                end
              end

              # Delete photos that are not in the keep list
              photos_to_delete.each do |photo|

                begin
                  photo.destroy!
                rescue => e
                  Rails.logger.error "Failed to delete photo ID #{photo.id}: #{e.message}"
                end
              end

            else
              # No photo management detected - preserve all existing photos
              # This happens during draft updates when user doesn't interact with existing photos

            end

            # Reset the cached photos to ensure fresh load after any changes
            offer.reload
            offer.instance_variable_set(:@photos, nil)

          end

          # Helper methods for photo processing
          def extract_title_from_photo(photo)
            title = if photo.is_a?(Hash)
                      photo[:title] || photo["title"] || "image"
                    elsif photo.respond_to?(:title)
                      photo.title || "image"
                    else
                      "image"
                    end

            # Ensure title is in proper I18n format for Decidim
            if title.is_a?(Hash)
              title
            else
              { "pl" => title.to_s, "en" => title.to_s }
            end
          end

          def extract_content_type_from_photo(photo)
            if photo.is_a?(Hash)
              photo[:content_type] || photo["content_type"] || "image/jpeg"
            elsif photo.respond_to?(:content_type)
              photo.content_type || "image/jpeg"
            else
              "image/jpeg"
            end
          end

          def institution_can_create_offers?
            institution = @offer&.institution || @main_offer&.institution

            return false unless institution

            # Block only NEW status - organizer must wait for admin action
            institution.status != Institutions::Enums::InstitutionStatus::NEW
          end

          # Check if the offer has been published at least once
          # Questionnaire can only be edited before the first publication
          def offer_was_published?
            # Check if main offer was ever activated (published) by checking last_activated_at
            # This field is set when offer becomes active for the first time
            return true if main_offer.last_activated_at.present?

            # Also check main offer's status - if it's active or any published status, it means it was published
            return true if main_offer.status_active? ||
                           main_offer.status_published_changes_required? ||
                           main_offer.status_published_verifying? ||
                           main_offer.status_expired? ||
                           main_offer.status_archived?

            # If main offer is in draft states (verifying, changes_required, revision) and never activated, it wasn't published yet
            false
          end

          # Determine if we should create a revision offer
          # Revision is NOT created only for draft offers being edited or submitted for first verification
          def should_create_revision_for_offer?(offer)
            # Don't create revision for draft offers (before any verification)
            # This covers: editing draft, submitting draft -> verifying
            return false if offer.status_draft?
            
            # Always create revision for offers in changes_required status
            # Administrator or organizer editing after rejection
            return true if offer.status_changes_required?
            
            # For verifying status, create revision only if offer was published before
            # This prevents creating revision when draft -> verifying
            return offer_was_published? if offer.status_verifying?
            
            # For any published status, always create revision
            return true if offer.status_active? ||
                          offer.status_published_changes_required? ||
                          offer.status_published_verifying? ||
                          offer.status_expired? ||
                          offer.status_archived?
            
            # Default: don't create revision
            false
          end

          def notify_admins_about_updated_offer(offer)
            # Get admins with email_oferta_nowa_a notification enabled (default: true)
            # Using find_each to avoid loading all records into memory and prevent N+1 queries
            admins = Decidim::Volunteering::NotificationHelper.admins_with_new_offer_notifications(offer.organization)

            admins.find_each do |admin|
              Decidim::Volunteering::Offers::Admin::VerificationOfferMailer.send_new_offer_to_admin(admin, offer).deliver_later
            end
          end
        end
      end
    end
  end
end
