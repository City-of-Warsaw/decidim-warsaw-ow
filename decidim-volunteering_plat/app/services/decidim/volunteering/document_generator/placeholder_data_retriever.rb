# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      # Service class for retrieving and managing placeholder data for document generation
      class PlaceholderDataRetriever
        include Decidim::Volunteering::WorkCardsHelper
        
        attr_reader :user, :offer, :data_cache, :application

        def initialize(user, offer = nil)
          @user = user
          @offer = offer
          @data_cache = {}
          @application = find_user_application if offer.present?
        end

        def retrieve_all_data
          Rails.logger.debug "PlaceholderDataRetriever: Starting to retrieve all data for user #{user&.id}, offer #{offer&.id}"
          Rails.logger.debug "Application found: #{application&.id}" if application
          
          result = DocumentTemplate.available_placeholders.each_with_object({}) do |placeholder, data|
            key = placeholder[:key]
            Rails.logger.debug "Retrieving data for placeholder: #{key}"
            value = retrieve_data_for_placeholder(key)
            Rails.logger.debug "Retrieved value for #{key}: #{value.inspect}"
            data[key] = value
          end
          
          Rails.logger.debug "Final result from PlaceholderDataRetriever: #{result.inspect}"
          result
        end

        def retrieve_data_for_placeholder(placeholder_key)
          return data_cache[placeholder_key] if data_cache.key?(placeholder_key)

          Rails.logger.debug "Retrieving data for placeholder: #{placeholder_key}"

          result = case placeholder_key
                   when "[Imię_i_nazwisko]"
                     retrieve_full_name
                   when "[PESEL]"
                     retrieve_pesel
                   when "[Adres_zamieszkania]"
                     retrieve_address
                   when "[Data_urodzenia]"
                     retrieve_birth_date
                   when "[Numer_telefonu]"
                     retrieve_phone_number
                   when "[Adres_email]"
                     retrieve_email
                   when "[Stanowiska]"
                     retrieve_positions
                   when "[Liczba_godzin]"
                     retrieve_work_hours
                   when "[Daty_zaangażowania]"
                     retrieve_engagement_dates
                   else
                     I18n.t("placeholders.missing_data.unknown_placeholder", scope: "decidim.volunteering.document_generator.models")
                   end

          Rails.logger.debug "Retrieved result for #{placeholder_key}: #{result}"
          data_cache[placeholder_key] = result
          result
        rescue StandardError => e
          Rails.logger.error "Error retrieving data for placeholder #{placeholder_key}: #{e.message}"
          Rails.logger.error "Backtrace: #{e.backtrace.join("\n")}"
          "#{I18n.t("placeholders.missing_data.error_prefix", scope: "decidim.volunteering.document_generator.models")}: #{e.message}"
        end

        private

        def retrieve_full_name
          # Always use data from decidim_volunteering_user_additional_data table
          additional_data = user.additional_data
          if additional_data&.first_name.present? && additional_data&.last_name.present?
            "#{additional_data.first_name} #{additional_data.last_name}".strip
          else
            # Fallback to user.name only if additional_data is missing
            user.name || I18n.t("placeholders.missing_data.full_name", scope: "decidim.volunteering.document_generator.models")
          end
        end

        def retrieve_pesel
          # Always use data from decidim_volunteering_user_additional_data table
          additional_data = user.additional_data
          additional_data&.pesel || I18n.t("placeholders.missing_data.pesel", scope: "decidim.volunteering.document_generator.models")
        end

        def retrieve_address
          # Always use data from decidim_volunteering_user_additional_data table
          additional_data = user.additional_data
          return I18n.t("placeholders.missing_data.address", scope: "decidim.volunteering.document_generator.models") unless additional_data

          address_parts = []
          address_parts << additional_data.street_name if additional_data.street_name.present?
          address_parts << additional_data.building_no if additional_data.building_no.present?
          address_parts << "/#{additional_data.apartment_no}" if additional_data.apartment_no.present?
          
          if additional_data.postal_code.present? && additional_data.city.present?
            address_parts << "#{additional_data.postal_code} #{additional_data.city}"
          end
          
          address_parts.any? ? address_parts.join(", ") : I18n.t("placeholders.missing_data.address", scope: "decidim.volunteering.document_generator.models")
        end

        def retrieve_birth_date
          # Always use data from decidim_volunteering_user_additional_data table
          additional_data = user.additional_data
          birth_date = additional_data&.birth_date
          
          if birth_date.present?
            if birth_date.is_a?(String)
              begin
                Date.parse(birth_date).strftime('%d.%m.%Y')
              rescue Date::Error
                birth_date # return as-is if can't parse
              end
            else
              birth_date.strftime('%d.%m.%Y')
            end
          else
            I18n.t("placeholders.missing_data.birth_date", scope: "decidim.volunteering.document_generator.models")
          end
        end

        def retrieve_phone_number
          # Always use data from decidim_volunteering_user_additional_data table
          additional_data = user.additional_data
          additional_data&.phone_number || I18n.t("placeholders.missing_data.phone", scope: "decidim.volunteering.document_generator.models")
        end

        def retrieve_email
          # Email is always retrieved from main user account
          user.email || I18n.t("placeholders.missing_data.email", scope: "decidim.volunteering.document_generator.models")
        end

        def retrieve_positions
          return I18n.t("placeholders.missing_data.no_offer", scope: "decidim.volunteering.document_generator.models") unless offer

          Rails.logger.debug "Retrieving positions for application: #{application&.id}"

          if application.present?
            # Use the application's positions directly
            begin
              positions = application.positions
              Rails.logger.debug "Found positions for application: #{positions.map(&:id)}"
              
              if positions.any?
                # Use translated title field
                translated_positions = positions.map do |position|
                  translated_attribute(position.title)
                end
                result = translated_positions.join(", ")
                Rails.logger.debug "Translated positions: #{result}"
                result
              else
                I18n.t("placeholders.missing_data.no_positions", scope: "decidim.volunteering.document_generator.models")
              end
            rescue StandardError => e
              Rails.logger.error "Error accessing application positions: #{e.message}"
              I18n.t("placeholders.missing_data.position_read_error", scope: "decidim.volunteering.document_generator.models")
            end
          else
            # Fallback to old method
            Rails.logger.debug "No application found, using fallback method"
            begin
              applications = Decidim::Volunteering::Offers::OfferApplication
                            .joins(:offer)
                            .where(
                              decidim_user_id: user.id,
                              decidim_volunteering_offer_id: offer.id,
                              application_status: "accepted"
                            )

              if applications.any?
                # Get unique positions from accepted applications using proper model relations
                position_ids = applications.joins(:offer_application_positions)
                                         .pluck("decidim_volunteering_offer_application_positions.decidim_offer_position_id")
                                         .uniq
                
                positions = Decidim::Volunteering::Position.where(id: position_ids)
                
                if positions.any?
                  # Use translated title field
                  translated_positions = positions.map do |position|
                    translated_attribute(position.title)
                  end
                  translated_positions.join(", ")
                else
                  I18n.t("placeholders.missing_data.no_positions", scope: "decidim.volunteering.document_generator.models")
                end
              else
                I18n.t("placeholders.missing_data.no_accepted_applications", scope: "decidim.volunteering.document_generator.models")
              end
            rescue StandardError => e
              Rails.logger.error "Error in fallback position retrieval: #{e.message}"
              I18n.t("placeholders.missing_data.position_read_error", scope: "decidim.volunteering.document_generator.models")
            end
          end
        end

        def retrieve_work_hours
          return I18n.t("placeholders.missing_data.no_offer", scope: "decidim.volunteering.document_generator.models") unless offer

          # Get final (approved) and not withdrawn work cards for user in this offer
          work_cards = Decidim::Volunteering::WorkCard
                      .joins(:offer)
                      .where(
                        decidim_user_id: user.id,
                        decidim_volunteering_offer_id: offer.id
                      )
                      .visible_to_volunteers

          # Sum hours from work card entries
          total_hours = Decidim::Volunteering::WorkCardEntry
                       .joins(:work_card)
                       .where(work_card: work_cards)
                       .sum(:hours) || 0
          format_work_hours(total_hours)
        end

        def retrieve_engagement_dates
          return I18n.t("placeholders.missing_data.no_offer", scope: "decidim.volunteering.document_generator.models") unless offer

          # Get final (approved) and not withdrawn work cards for user in this offer
          work_cards = Decidim::Volunteering::WorkCard
                      .joins(:offer)
                      .where(
                        decidim_user_id: user.id,
                        decidim_volunteering_offer_id: offer.id
                      )
                      .visible_to_volunteers

          if work_cards.any?
            # Get all work card entries for these work cards, ordered by start_date
            work_card_entries = Decidim::Volunteering::WorkCardEntry
                               .joins(:work_card)
                               .where(work_card: work_cards)
                               .order(:start_date)

            if work_card_entries.any?
              start_date = work_card_entries.first.start_date.to_date
              end_date = work_card_entries.last.end_date.to_date
              
              if start_date == end_date
                start_date.strftime('%d.%m.%Y')
              else
                "#{start_date.strftime('%d.%m.%Y')} - #{end_date.strftime('%d.%m.%Y')}"
              end
            else
              I18n.t("placeholders.missing_data.no_approved_work_cards", scope: "decidim.volunteering.document_generator.models")
            end
          else
            I18n.t("placeholders.missing_data.no_approved_work_cards", scope: "decidim.volunteering.document_generator.models")
          end
        end

        def find_user_application
          return nil unless offer.present?
          
          offer.applications
               .where(decidim_user_id: user.id)
               .first
        end

        def translated_attribute(attribute)
          if attribute.is_a?(Hash)
            attribute[I18n.locale.to_s] || attribute.values.first
          else
            attribute
          end
        end
      end
    end
  end
end
