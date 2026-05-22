# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Wrapper class to unify different document types interface
      class DocumentWrapper
        attr_reader :document, :type

        def initialize(document, type)
          @document = document
          @type = type
        end

        def id
          return "withdrawn" if type == :work_card_withdrawn
          document.id
        end

        def name
          case type
          when :work_card
            document.version_title
          when :work_card_withdrawn
            I18n.t("work_card_withdrawn_title", scope: "decidim.volunteering.offers.user_applications")
          when :offer_file
            document.name
          when :generated_document
            document.display_name || document.template.name[I18n.locale.to_s] || document.template.name.values.first
          end
        end

        def created_at
          return Time.current if type == :work_card_withdrawn
          document.created_at
        end

        def searchable_text
          case type
          when :work_card
            document.version_title
          when :work_card_withdrawn
            I18n.t("work_card_withdrawn_title", scope: "decidim.volunteering.offers.user_applications")
          when :offer_file
            document.name || ""
          when :generated_document
            name || ""
          end
        end

        def download_url(application_id = nil)
          case type
          when :work_card
            # Use the new work card PDF download route
            app_id = application_id || document.user.applications.find_by(offer: document.offer)&.id
            "/moje-wolontariaty/indywidualne/#{app_id}/dokumenty/#{document.id}/karta-pracy" if app_id
          when :work_card_withdrawn
            nil # No download for withdrawn cards
          when :offer_file
            "/moje-wolontariaty/indywidualne/#{application_id}/dokumenty/#{document.id}/plik"
          when :generated_document
            # We need the application_id to build the path
            app_id = application_id || document.application.id
            "/moje-wolontariaty/indywidualne/#{app_id}/dokumenty/#{document.id}/download"
          end
        end

        def download_label
          case type
          when :work_card
            I18n.t("download_work_card_pdf", scope: "decidim.volunteering.offers.user_applications")
          when :work_card_withdrawn
            nil # No download button for withdrawn cards
          when :offer_file
            file_extension = document.offer_file&.filename&.to_s&.split('.')&.last&.upcase
            "#{I18n.t('download_file', scope: 'decidim.volunteering.offers.user_applications')} #{file_extension}"
          when :generated_document
            I18n.t("download_pdf", scope: "decidim.volunteering.offers.user_applications")
          end
        end

        def can_download?
          case type
          when :work_card
            # Work card is downloadable if it's in final state and has entries
            document.final? && document.work_card_entries.any?
          when :work_card_withdrawn
            false # Withdrawn cards cannot be downloaded
          when :offer_file
            document.offer_file&.attached?
          when :generated_document
            document.can_be_downloaded_by?(document.application.user)
          end
        end

        def has_external_link?
          return false if type == :work_card_withdrawn
          type == :offer_file && document.offer_file&.attached?
        end

        def additional_info
          case type
          when :work_card
            nil
          when :work_card_withdrawn
            I18n.t("work_card_withdrawn_message", scope: "decidim.volunteering.offers.user_applications")
          when :offer_file
            nil
          when :generated_document
            if document.valid_until.present?
              I18n.t("valid_until", scope: "decidim.volunteering.offers.user_applications") + " " +
              I18n.l(document.valid_until, format: :short)
            end
          end
        end

        def css_classes
          base_classes = %w[
            flex flex-row items-center justify-between gap-2 
            bg-neutral-5 rounded-sm border border-neutral-50 px-3.5 py-4
          ]
          
          case type
          when :work_card
            base_classes + ["document-tile", "work-card-tile"]
          when :work_card_withdrawn
            base_classes + ["document-tile", "work-card-withdrawn-tile", "bg-yellow-50", "border-yellow-200"]
          when :offer_file
            base_classes + ["document-tile", "offer-file-tile"]
          when :generated_document
            base_classes + ["document-tile", "generated-document-tile"]
          end
        end

        def tile_id
          "document-tile-#{type}-#{id}"
        end

        def is_withdrawn_notice?
          type == :work_card_withdrawn
        end
      end
    end
  end
end
