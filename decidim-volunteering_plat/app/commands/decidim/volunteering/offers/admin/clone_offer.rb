# frozen_string_literal: true

require 'stringio'

module Decidim
  module Volunteering
    module Offers
      module Admin
        class CloneOffer < Decidim::Command
          include ::Decidim::MultipleAttachmentsMethods
          include ::Decidim::GalleryMethods
          include ActsAsOfferCrud

          include Decidim::Volunteering::Forms::RegistrationFormCreator

          # Public: Initializes the command.
          #
          # form - A form object with the params.
          def initialize(form, questionnaire_form)
            @form = form
            @questionnaire_form = questionnaire_form
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form was not valid and we could not proceed.
          #
          # Returns nothing.
          def call
            set_questionnaire_base_fields
            unless institution_can_create_offers?
              return broadcast(:invalid, :institution_not_verified)
            end

            if form.invalid?
              Rails.logger.error("[CLONE_OFFER] Form validation failed: #{form.errors.full_messages.join(', ')}")
              return broadcast(:invalid)
            end

            # Skip early questionnaire validation for cloning
            # The questionnaire will be created fresh and validated in process_registration_questionnaire
            # Validating here would fail because question IDs refer to the original offer's questions
            # which don't exist yet in the cloned offer's context
            if @questionnaire_form.invalid?
              Rails.logger.debug("[CLONE_OFFER] Questionnaire form has validation errors, but continuing (will be validated during questionnaire creation)")
            end

            offer = create_offer

            if offer.persisted?
              broadcast(:ok, offer)
            else
              broadcast(:invalid, offer)
            end
          end

          def questionnaire_for = offer

          private

          attr_reader :form, :attachment, :offer

          def create_offer
            PaperTrail.request(enabled: false) do
              @offer = build_offer
              @offer.id = nil
            end

            if @offer.invalid?
              Rails.logger.error("Offer validation errors: #{@offer.errors.full_messages.join(', ')}")
            end

            return @offer unless @offer.valid?

            Decidim.traceability.perform_action!(:clone, @offer, @user) do
              transaction do
                @offer.save!
                @attached_to = @offer

                # Handle attachments from form input (like UpdateOffer)
                if process_attachments?
                  build_attachments
                  return broadcast(:invalid) if attachments_invalid?
                end

                if process_gallery?
                  build_gallery
                  return broadcast(:invalid) if gallery_invalid?
                end

                # Copy remaining attachments from the original offer that weren't managed by form
                copy_all_attachments_from_original_offer

                # Clean up attachments based on form management
                document_cleanup!
                photo_cleanup!

                # Create new attachments from form
                create_attachments if process_attachments?
                create_gallery if process_gallery?

                assign_categories(@offer)
                create_tasks(@offer)
                create_additional_requirements(@offer)
                create_positions(@offer) if @offer.positions_enabled?
                create_extra_benefits(@offer)
                process_registration_questionnaire
              end

              @offer
            end
          end

          def copy_all_attachments_from_original_offer

            original_offer = get_original_offer
            unless original_offer
              Rails.logger.debug "No original offer found for cloning attachments"
              return
            end

            # Copy all documents from original offer
            original_offer.documents.each do |document|
              # WUM-2844: documents resent by the form are created from it (with their current title), not copied twice.
              next if Array(@documents).any? { |resent| resent.file.blob&.signed_id == document.file.blob&.signed_id }
              Rails.logger.debug "Copying document: #{document.title}"
              copy_attachment(document, @attached_to)
            end

            # Copy all photos from original offer
            original_offer.photos.each do |photo|
              next if Array(@photos).any? { |resent| resent.file.blob&.signed_id == photo.file.blob&.signed_id }
              Rails.logger.debug "Copying photo: #{photo.title}"
              copy_attachment(photo, @attached_to)
            end
          end

          def get_original_offer
            # Try to get from context first (set in controller)
            original_offer = form.context[:current_offer] if form.context.present?

            # Fallback: try to get from form if it was created with from_model
            if original_offer.blank? && form.respond_to?(:resource) && form.resource.present?
              original_offer = form.resource
            end

            original_offer
          end

          def build_attachments
            @documents = []

            # Get IDs that are already preserved from form.documents to avoid duplicates
            preserved_main_offer_ids = @form.documents.map { |doc|
              doc.is_a?(Hash) ? doc[:id] : doc&.id
            }.compact

            # Process new documents from add_documents (if available)
            if @form.respond_to?(:add_documents) && @form.add_documents.present?
              @form.add_documents.compact_blank.each do |attachment|
                next if attachment.blank?

                # Skip if this attachment is already in form.documents (already preserved)
                attachment_id = attachment.is_a?(Hash) ? attachment[:id] : attachment&.id
                next if attachment_id && preserved_main_offer_ids.include?(attachment_id)

                # Additional safety checks
                signed_id = signed_id_for(attachment)
                next if signed_id.blank?

                begin
                  @documents << Decidim::Attachment.new(
                    title: title_for(attachment),
                    attached_to: @attached_to,
                    file: signed_id,
                    content_type: content_type_for(attachment)
                  )
                rescue => e
                  Rails.logger.error("Failed to create attachment from add_documents: #{e.message}")
                  next
                end
              end
            end
          end

          def process_attachments?
            # Process attachments if we have new documents to add
            @form.respond_to?(:add_documents) && @form.add_documents.compact_blank.any?
          end

          def build_gallery
            @photos = []
            @gallery = @photos # Initialize @gallery for compatibility with parent module

            # Process new photos from add_photos (if available)
            if @form.respond_to?(:add_photos) && @form.add_photos.present?
              @form.add_photos.compact_blank.each do |photo|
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
              Rails.logger.debug "Skipping existing photo ID #{photo_id} - it should be preserved automatically"
              return
            end

            # This is a new photo with signed_id or file
            if signed_id.present?
              begin
                Rails.logger.debug "Creating new photo from #{source}: signed_id/file=#{signed_id}"
                new_photo = Decidim::Attachment.new(
                  title: extract_title_from_photo(photo),
                  attached_to: @attached_to,
                  file: signed_id,
                  content_type: extract_content_type_from_photo(photo)
                )
                @photos << new_photo
                # Note: @gallery points to @photos, so no need to add twice
                Rails.logger.debug "Successfully created new photo from #{source}"
              rescue => e
                Rails.logger.error("Failed to create photo from #{source}: #{e.message}")
                Rails.logger.error("Photo data: #{photo.inspect}")
                Rails.logger.error("Backtrace: #{e.backtrace.first(5).join('\n')}")
              end
            else
              Rails.logger.debug "No signed_id/file for photo from #{source}, skipping: #{photo.inspect}"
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
                Rails.logger.debug "Skipping existing photo ID #{photo_id} in process_gallery? check"
                next false
              end

              signed_id.present?
            }

            has_add_photos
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

          def copy_attachment(resource, target_offer)
            return unless resource&.file&.attached?
            return if resource.attached_to == target_offer # Prevent copying to the same target

            begin
              # Create a physical copy of the file blob to prevent sharing blobs between offers
              # This ensures that when one offer is deleted, it doesn't affect the other
              original_blob = resource.file.blob

              # Download the original file data in chunks to handle large files
              file_data = StringIO.new
              original_blob.download { |chunk| file_data.write(chunk) }
              file_data.rewind

              # Create new attachment with basic attributes
              attachment_attributes = resource.attributes.except(
                'id', 'created_at', 'updated_at', 'attached_to_id', 'attached_to_type', 'weight'
              )

              new_attachment = Decidim::Attachment.new(attachment_attributes)
              new_attachment.attached_to = target_offer
              new_attachment.weight = resource.weight || 0

              # Attach the file data to the new attachment BEFORE saving
              new_attachment.file.attach(
                io: file_data,
                filename: original_blob.filename.to_s,
                content_type: original_blob.content_type
              )

              # Save the new attachment
              new_attachment.save!

            rescue => e
              Rails.logger.error("Failed to copy attachment: #{e.message}")
              Rails.logger.error("Resource: #{resource.inspect}")
              Rails.logger.error("Target: #{target_offer.inspect}")
              Rails.logger.error(e.backtrace.join("\n"))
              # Don't raise the error to prevent breaking the whole cloning process
            end
          end

          def build_offer
            Decidim::Volunteering::Offer.new(offer_attributes_from_form)
          end

          def assign_categories(offer)
            offer.categories = Decidim::Volunteering::Offers::Category.where(id: form.categories)
          end

          def create_tasks(offer)
            form.tasks_to_persist.each do |task|
              Decidim::Volunteering::Task.create!(
                offer:,
                title: task.title
              )
            end
          end

          def create_additional_requirements(offer)
            form.additional_requirements_to_persist.each do |additional_requirement|
              Decidim::Volunteering::AdditionalRequirement.create!(
                offer:,
                title: additional_requirement.title
              )
            end
          end

          def create_positions(offer)
            form.positions_to_persist.each do |position|
              Decidim::Volunteering::Position.create!(
                offer:,
                title: position.title,
                description: position.description
              )
            end
          end

          def create_extra_benefits(offer)
            form.extra_benefits_to_persist.each do |extra_benefit|
              Decidim::Volunteering::Benefit.create!(
                offer:,
                title: extra_benefit.title
              )
            end
          end

          def institution_can_create_offers?

            institution = if form.respond_to?(:current_user) && form.current_user&.organizer?
                            Rails.logger.debug "Using current_user.institution"
                            form.current_user.institution
                          else
                            Rails.logger.debug "Trying to find Institution with ID: #{form.decidim_volunteering_institution_id}"
                            if form.decidim_volunteering_institution_id.present?
                              Decidim::Volunteering::Institutions::Institution.find(form.decidim_volunteering_institution_id)
                            else
                              Rails.logger.error "decidim_volunteering_institution_id is blank!"
                              nil
                            end
                          end

            return false unless institution

            # Block only NEW status - organizer must wait for admin action
            result = institution.status != Institutions::Enums::InstitutionStatus::NEW
            Rails.logger.debug "Institution can create offers: #{result}"
            result
          end

          # Clean up documents based on form management (similar to UpdateOffer)
          def document_cleanup!(include_all_attachments: false)
            documents = include_all_attachments ? offer.attachments.with_attached_file : offer.documents

            # Check for document management signals
            has_remove_documents_flag = @form.context[:remove_documents].present?
            has_add_documents_management = @form.respond_to?(:add_documents) && @form.add_documents.present?
            has_explicit_document_management = @form.documents.present?

            user_is_managing_documents = has_remove_documents_flag || has_explicit_document_management || has_add_documents_management

            # Only clean up documents if user is actually managing them
            if user_is_managing_documents
              # For cloned offers, we need to match by title since IDs change during copy
              titles_to_keep = []

              # From form.documents (current documents)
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
                    titles_to_keep << title if title.present?
                  end
                end
              end

              # Check each document in the current offer against titles to keep
              documents.each do |document|
                doc_title = document.title.is_a?(Hash) ? document.title.values.first : document.title

                unless titles_to_keep.include?(doc_title)
                  begin
                    document.destroy!
                  rescue => e
                    Rails.logger.error "Failed to delete document ID #{document.id}: #{e.message}"
                  end
                end
              end
            end

            offer.reload
            offer.instance_variable_set(:@documents, nil)
          end

          # Clean up photos based on form management (similar to UpdateOffer)
          def photo_cleanup!(include_all_attachments: false)
            photos = include_all_attachments ? offer.attachments.with_attached_file : offer.photos

            # Check for photo management signals
            has_remove_photos_flag = form.context[:remove_photos].present?
            has_add_photos_management = form.respond_to?(:add_photos) && form.add_photos.present?
            has_explicit_photo_management = form.photos.present?

            user_is_managing_photos = has_remove_photos_flag || has_explicit_photo_management || has_add_photos_management

            # Only clean up photos if user is actually managing them
            if user_is_managing_photos
              # For cloned offers, we need to match by title since IDs change during copy
              titles_to_keep = []

              # From form.photos (current photos)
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
                    titles_to_keep << title if title.present?
                  end
                end
              end

              # Check each photo in the current offer against titles to keep
              photos.each do |photo|
                photo_title = photo.title.is_a?(Hash) ? photo.title.values.first : photo.title

                unless titles_to_keep.include?(photo_title)
                  begin
                    photo.destroy!
                  rescue => e
                    Rails.logger.error "Failed to delete photo ID #{photo.id}: #{e.message}"
                  end
                end
              end
            end

            # Reset the cached photos to ensure fresh load after any changes
            offer.reload
            offer.instance_variable_set(:@photos, nil)
          end

          def create_attachments
            @documents.each(&:save!) if @documents.present?
          end

          def create_gallery
            @photos.each(&:save!) if @photos.present?
          end

          # Validation methods for attachments and gallery
          def attachments_invalid?
            return false unless @documents

            @documents.each do |document|
              next if document.valid?

              # Copy validation errors to form for display
              document.errors.each do |error|
                form.errors.add(:documents, error.message)
              end
              return true
            end

            false
          end

          def gallery_invalid?
            return false unless @photos

            @photos.each do |photo|
              next if photo.valid?

              # Copy validation errors to form for display
              photo.errors.each do |error|
                form.errors.add(:photos, error.message)
              end
              return true
            end

            false
          end
        end
      end
    end
  end
end
