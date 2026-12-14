# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      # Model for generated documents in the document generator
      class GeneratedDocument < Decidim::ApplicationRecord
        self.table_name = "decidim_volunteering_document_generator_documents"
        include Decidim::TranslatableResource
        
        belongs_to :organization, foreign_key: "decidim_organization_id", class_name: "Decidim::Organization"
        belongs_to :template, foreign_key: "decidim_document_template_id", class_name: "Decidim::Volunteering::DocumentGenerator::DocumentTemplate"
        belongs_to :generated_by, foreign_key: "decidim_generated_by_id", class_name: "Decidim::User"
        belongs_to :offer, foreign_key: "decidim_volunteering_offer_id", class_name: "Decidim::Volunteering::Offer", optional: true
        belongs_to :application, foreign_key: "decidim_volunteering_application_id", class_name: "Decidim::Volunteering::Offers::OfferApplication", optional: true
        
        validates :template, presence: true
        validates :generated_by, presence: true
        validates :organization, presence: true

        validate :valid_until_must_be_in_future, if: -> { valid_until.present? }

        translatable_fields :custom_name

        # Set default values
        after_initialize :set_defaults

        scope :recent, -> { order(created_at: :desc) }
        scope :with_valid_until, -> { where.not(valid_until: nil) }
        scope :expired, -> { where("valid_until < ?", Time.current) }
        scope :valid, -> { where("valid_until IS NULL OR valid_until >= ?", Time.current) }
        scope :visible_to_volunteers, -> { where(visible_to_volunteers: true) }
        scope :drafts, -> { where(visible_to_volunteers: false) }
        scope :by_recipient, ->(user_id) { joins(:application).where(decidim_volunteering_offer_applications: { decidim_user_id: user_id }) }
        scope :downloaded, -> { where("downloads_count > 0") }
        scope :never_downloaded, -> { where(downloads_count: 0) }
        scope :not_deleted, -> { where(deleted_at: nil) }
        scope :deleted, -> { where.not(deleted_at: nil) }

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::DocumentGenerator::AdminLog::GeneratedDocumentPresenter
        end

        def display_name
          # Check if custom name exists in current language
          if custom_name.present? && custom_name.is_a?(Hash)
            custom_name_text = custom_name[I18n.locale.to_s] || custom_name[organization.default_locale] || custom_name.values.first
            return custom_name_text if custom_name_text.present?
          elsif custom_name.present? && custom_name.is_a?(String)
            return custom_name
          end
          
          # Template always exists (even if soft deleted), so we can safely call it
          if template.present?
            template_name = template.name[I18n.locale.to_s] || template.name[organization.default_locale]
            return template_name if template_name.present?
          end
          
          # Fallback
          "Document"
        end

        def file_name
          "#{display_name.parameterize}.pdf"
        end

        def editable?
          true
        end

        def deletable?
          true
        end

        def deleted?
          deleted_at.present?
        end

        def soft_delete!
          update!(deleted_at: Time.current)
        end

        def restore!
          update!(deleted_at: nil)
        end

        def expired?
          valid_until.present? && valid_until < Time.current
        end

        def document_valid?
          valid_until.nil? || valid_until >= Time.current
        end

        def recipient_name
          if application&.user&.additional_data&.first_name.present? && application&.user&.additional_data&.last_name.present?
            "#{application.user.additional_data.first_name} #{application.user.additional_data.last_name}".strip
          else
            application&.user&.name || I18n.t("unknown_recipient", scope: "decidim.volunteering.document_generator")
          end
        end

        def status
          return "draft" unless visible_to_volunteers

          "published"
        end

        def self.ransackable_attributes(_auth_object = nil)
          authorizable_ransackable_attributes + %w(status)
        end

        def self.ransackable_associations(_auth_object = nil)
          authorizable_ransackable_associations
        end

        def status_label
          case status
          when 'draft'
            I18n.t('draft', scope: 'decidim.admin.document_generator.generated_documents.statuses')
          when 'published'
            I18n.t('published', scope: 'decidim.admin.document_generator.generated_documents.statuses')
          end
        end

        def document_name
          # custom_name is now always set during document creation
          if custom_name.present? && custom_name.is_a?(Hash)
            custom_name_text = custom_name[I18n.locale.to_s] || custom_name[organization.default_locale] || custom_name.values.first
            return custom_name_text if custom_name_text.present?
          elsif custom_name.present? && custom_name.is_a?(String)
            return custom_name
          end
          
          # Fallback for old documents created before this change
          template&.name&.dig(I18n.locale.to_s) || template&.name&.values&.first || 'Unnamed Document'
        end

        def generate_content
          return nil unless template&.content.present? && data_snapshot.present?

          # Handle multilingual content
          template_content = if template.content.is_a?(Hash)
            # Use current locale or fallback to first available language
            template.content[I18n.locale.to_s] || 
            template.content[organization.default_locale] || 
            template.content.values.first
          else
            template.content
          end

          return nil unless template_content.present?

          content = template_content.dup

          # Replace placeholders with data from snapshot
          data_snapshot.each do |placeholder, value|
            if value.present?
              # Sanitize value before replacement to prevent XSS
              safe_value = ActionController::Base.helpers.sanitize(value.to_s)
              content.gsub!(placeholder, safe_value)
            end
          end

          # Sanitize the final HTML content for PDF generation
          sanitize_html_for_pdf(content)
        end

        def create_snapshots!
          snapshot_data = create_data_snapshot
          self.data_snapshot = snapshot_data
          
          # Process custom name with placeholders if template has placeholders in name
          process_custom_name_with_placeholders!
          
          save!
        end
        
        # Process template name and replace placeholders to create custom_name
        def process_custom_name_with_placeholders!
          return unless template&.name.present?
          
          # Get template name in all languages from template
          if template.name.is_a?(Hash)
            processed_names = {}
            
            template.name.each do |locale, template_name|
              next unless template_name.present?
              
              processed_name = template_name.dup
              
              # Replace placeholders with data from snapshot if available
              if data_snapshot.present?
                data_snapshot.each do |placeholder, value|
                  if value.present? && processed_name.include?(placeholder)
                    # Sanitize value for use in filename/title
                    safe_value = sanitize_value_for_name(value.to_s)
                    processed_name.gsub!(placeholder, safe_value)
                  end
                end
              end
              
              processed_names[locale] = processed_name
            end
            
            self.custom_name = processed_names
          else
            # Handle string template name
            processed_name = template.name.dup
            
            # Replace placeholders with data from snapshot if available
            if data_snapshot.present?
              data_snapshot.each do |placeholder, value|
                if value.present? && processed_name.include?(placeholder)
                  # Sanitize value for use in filename/title
                  safe_value = sanitize_value_for_name(value.to_s)
                  processed_name.gsub!(placeholder, safe_value)
                end
              end
            end
            
            self.custom_name = processed_name
          end
        end
        
        # Sanitize value for use in document names/titles
        def sanitize_value_for_name(value)
          # Remove any potentially harmful characters but keep spaces and basic punctuation
          value.gsub(/[<>&"']/, '')
               .strip
        end
        
        # Sanitize HTML content specifically for PDF generation
        def sanitize_html_for_pdf(content)
          return '' unless content.present?
          
          # Allow basic HTML tags that work well with PDF generation
          allowed_tags = %w[
            h1 h2 h3 h4 h5 h6 
            p br div span 
            strong b em i u 
            ul ol li 
            table thead tbody tr th td
            blockquote
          ]
          
          allowed_attributes = %w[
            class style
          ]
          
          # Sanitize content while preserving allowed HTML tags
          sanitized = ActionController::Base.helpers.sanitize(
            content, 
            tags: allowed_tags, 
            attributes: allowed_attributes
          )
          
          # Format for PDF generation
          format_html_for_pdf(sanitized)
        end
        
        # Format content specifically for PDF generation
        def format_html_for_pdf(content)
          # Replace common Unicode characters that might not render well in PDF
          content.gsub(/[""]/, '"')
                 .gsub(/['']/, "'")
                 .gsub(/–/, '-')
                 .gsub(/—/, '--')
                 .gsub(/…/, '...')
                 .gsub(/\u00A0/, ' ') # non-breaking space
        end

        def increment_downloads!
          current_count = downloads_count || 0
          new_count = current_count + 1
          
          update!(
            downloads_count: new_count,
            last_downloaded_at: Time.current
          )
        rescue StandardError => e
          Rails.logger.error "Error in increment_downloads!: #{e.message}"
          Rails.logger.error "Backtrace: #{e.backtrace.join("\n")}"
          raise e
        end

        def toggle_visibility!
          update!(visible_to_volunteers: !visible_to_volunteers)
        end

        def can_be_downloaded_by?(user)
          return true if generated_by == user || user.admin?
          return false unless visible_to_volunteers
          
          # Check if user is the recipient of this document
          application&.user == user
        end

        def template_deleted?
          template&.deleted?
        end

        private

        def set_defaults
          self.downloads_count ||= 0 if has_attribute?(:downloads_count)
          self.visible_to_volunteers = false if visible_to_volunteers.nil? && has_attribute?(:visible_to_volunteers)
        end

        def valid_until_must_be_in_future
          return unless valid_until.present? && valid_until.to_date < Date.current

          errors.add(:valid_until, I18n.t("must_be_in_future", scope: "decidim.volunteering.document_generator.models.generated_document.errors"))
        end

        def volunteers_list_must_be_valid_json
          # Removed - no longer needed
        end

        def create_data_snapshot
          return {} unless application&.user.present?
          
          # Retrieve current user data at generation time for placeholders
          # Pass the offer so PlaceholderDataRetriever can find the correct application
          retriever = PlaceholderDataRetriever.new(application.user, offer)
          retriever.retrieve_all_data
        rescue StandardError => e
          Rails.logger.error "Error in create_data_snapshot: #{e.message}"
          Rails.logger.error "Backtrace: #{e.backtrace.join("\n")}"
          {}
        end

        ransack_alias :template_type, :template_template_type
      end
    end
  end
end
