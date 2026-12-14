# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      # Model for document templates in the document generator
      class DocumentTemplate < Decidim::ApplicationRecord
        self.table_name = "decidim_volunteering_document_generator_templates"
        
        include Decidim::Traceable
        include Decidim::Loggable
        include Decidim::TranslatableResource
        include Decidim::Volunteering::Ransackable

        belongs_to :organization, foreign_key: "decidim_organization_id", class_name: "Decidim::Organization"
        belongs_to :author, foreign_key: "decidim_author_id", class_name: "Decidim::User"
        belongs_to :offer, foreign_key: "decidim_volunteering_offer_id", class_name: "Decidim::Volunteering::Offer", optional: true
        has_many :generated_documents, class_name: "Decidim::Volunteering::DocumentGenerator::GeneratedDocument", 
                 foreign_key: "decidim_document_template_id"

        translatable_fields :name, :content

        validates :name, presence: true
        validates :content, presence: true
        validates :template_type, presence: true, inclusion: { in: %w[institution administrator] }
        validates :author, presence: true
        validates :organization, presence: true
        validates :template_version, presence: true, numericality: { greater_than: 0 }
        validates :template_hash, presence: true

        validate :administrator_provided_templates_can_only_be_created_by_admins

        before_create :generate_template_hash_if_missing

        enum :template_type, {
          institution: "institution",
          administrator: "administrator"
        }

        scope :own_templates, -> { where(template_type: "institution") }
        scope :administrator_provided_templates, -> { where(template_type: "administrator") }
        scope :global_templates, -> { where(decidim_volunteering_offer_id: nil) }
        scope :offer_templates, ->(offer) { where(decidim_volunteering_offer_id: offer.id) }
        scope :for_offer_or_global, ->(offer) { where("decidim_volunteering_offer_id IS NULL OR decidim_volunteering_offer_id = ?", offer&.id) }
        scope :available_for_generation, -> { not_deleted.joins(:organization) }
        scope :not_deleted, -> { where(deleted_at: nil) }
        scope :deleted, -> { where.not(deleted_at: nil) }
        scope :with_work_hours, -> { where("content::text ILIKE '%[Liczba_godzin]%' OR content::text ILIKE '%[Daty_zaangażowania]%'") }
        scope :latest_versions, -> { where(id: select("MAX(id)").group(:template_hash)) }
        scope :by_template_hash, ->(hash) { where(template_hash: hash) }
        scope :ordered_by_version, -> { order(:template_version) }



        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::DocumentGenerator::AdminLog::DocumentTemplatePresenter
        end

        def self.available_placeholders
          [
            { key: "[Imię_i_nazwisko]", description: "Imię i nazwisko wolontariusza" },
            { key: "[PESEL]", description: "Numer PESEL wolontariusza" },
            { key: "[Adres_zamieszkania]", description: "Adres zamieszkania wolontariusza" },
            { key: "[Data_urodzenia]", description: "Data urodzenia wolontariusza" },
            { key: "[Numer_telefonu]", description: "Numer telefonu wolontariusza" },
            { key: "[Adres_email]", description: "Adres email wolontariusza" },
            { key: "[Stanowiska]", description: "Aktualne stanowiska wolontariusza" },
            { key: "[Liczba_godzin]", description: "Liczba godzin zrealizowanych przez wolontariusza (format: Xh Ymin)" },
            { key: "[Daty_zaangażowania]", description: "Przedział dat zaangażowania wolontariusza" }
          ]
        end

        def administrator_template?
          administrator?
        end

        def institution_template?
          institution?
        end

        def deletable?(user = nil)
          return false if deleted?
          
          if institution_template?
            true
          elsif administrator_template?
            # Administrator templates can only be deleted by admins
            user&.admin?
          else
            false
          end
        end

        def editable?(user = nil)
          return false if deleted?
          
          if institution_template?
            true
          elsif administrator_template?
            # Administrator templates can only be edited by admins
            user&.admin?
          else
            false
          end
        end

        def global?
          offer.nil?
        end

        def offer_specific?
          offer.present?
        end

        def scope_description
          if global?
            I18n.t("global", scope: "decidim.admin.document_generator.templates")
          else
            I18n.t("offer_specific", scope: "decidim.admin.document_generator.templates", offer_name: offer.title)
          end
        end

        def display_type
          administrator_template? ? I18n.t("provided_by_administrator", scope: "decidim.admin.document_generator.templates") :
                          I18n.t("institution", scope: "decidim.admin.document_generator.templates")
        end

        def can_generate_documents?
          organization.present? && !deleted?
        end

        def available_for_user?(user)
          return false unless user.present?
          return false if user.organization != organization
          return false if deleted?
          
          # Administrator templates are always available
          return true if administrator_template?
          
          # Institution templates are available if user is the author or admin
          return true if author == user
          return true if user.admin?
          
          false
        end

        def supports_work_card_approval?
          # Check if template supports work card approval info
          content_text = content.values.join(" ").downcase
          content_text.include?("work_card") || content_text.include?("praca") || content_text.include?("zaswiadczenie")
        end

        def soft_delete!
          update_columns(deleted_at: Time.current)
        end

        def restore!
          update!(deleted_at: nil)
        end

        def deleted?
          deleted_at.present?
        end

        def latest_version?
          return true unless template_hash.present?
          self.class.by_template_hash(template_hash).maximum(:template_version) == (template_version || 1)
        end

        def previous_versions
          return self.class.none unless template_hash.present?
          self.class.by_template_hash(template_hash).where("template_version < ?", template_version || 1).ordered_by_version
        end

        def next_versions
          return self.class.none unless template_hash.present?
          self.class.by_template_hash(template_hash).where("template_version > ?", template_version || 1).ordered_by_version
        end

        def all_versions
          return self.class.where(id: id) unless template_hash.present?
          self.class.by_template_hash(template_hash).ordered_by_version
        end

        def has_generated_documents?
          generated_documents.exists?
        end

        def create_new_version!(new_attributes = {})          
          # Generate template_hash if this is the first version
          if template_hash.blank?
            original_hash = generate_new_template_hash
            update_columns(template_hash: original_hash, template_version: 1) unless destroyed?
            next_version = 2
          else
            # Find the highest version for this template_hash
            max_version = self.class.by_template_hash(template_hash).maximum(:template_version) || 1
            next_version = max_version + 1
            original_hash = template_hash
          end
          
          new_version = self.class.new(
            organization: organization,
            author: new_attributes[:author] || author,
            name: new_attributes[:name] || name,
            content: new_attributes[:content] || content,
            template_type: template_type,
            decidim_volunteering_offer_id: new_attributes[:decidim_volunteering_offer_id] || decidim_volunteering_offer_id,
            template_hash: original_hash,
            template_version: next_version,
            description: new_attributes[:description] || description,
            available_placeholders: available_placeholders
          )
          
          new_version.save!
          new_version
        end

        private

        def generate_new_template_hash
          SecureRandom.hex(16)
        end

        def administrator_provided_templates_can_only_be_created_by_admins
          return unless administrator_template? && author.present?
          return if author.admin?

          errors.add(:template_type, I18n.t("errors.messages.administrator_templates_admin_only"))
        end

        def generate_template_hash_if_missing
          self.template_hash = SecureRandom.hex(16) if template_hash.blank?
        end

        def validate_placeholders_syntax
          return unless content.present?
          
          content.values.each do |text|
            # Check if all placeholders are from allowed list
            placeholders_in_text = text.scan(/\[[^\]]+\]/)
            invalid_placeholders = placeholders_in_text - self.class.available_placeholders.map { |p| p[:key] }
            
            if invalid_placeholders.any?
              errors.add(:content, "Contains invalid placeholders: #{invalid_placeholders.join(', ')}")
            end
          end
        end

        def duplicate!
          new_template = self.class.new(
            organization: organization,
            author: author,
            name: name.transform_values { |v| "#{v} (kopia)" },
            content: content,
            template_type: "institution",
            template_version: 1,
            template_hash: SecureRandom.hex(16)
          )
          new_template.save!
          new_template
        end

        def uses_work_hours_placeholder?
          content_text = content.values.join.downcase
          content_text.include?("[liczba_godzin]") || content_text.include?("[daty_zaangażowania]")
        end

        private

        def administrator_provided_templates_can_only_be_created_by_admins
          return unless administrator_template? && author.present?
          return if author.admin?

          errors.add(:template_type, I18n.t("errors.messages.administrator_templates_admin_only"))
        end

        def generate_template_hash_if_missing
          if template_hash.blank?
            self.template_hash = SecureRandom.hex(16)
          end
        end

        def generate_new_template_hash
          SecureRandom.hex(16)
        end
      end
    end
  end
end
