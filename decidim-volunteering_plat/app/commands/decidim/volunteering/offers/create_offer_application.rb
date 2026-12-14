# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class CreateOfferApplication < Decidim::Command
        include ::Decidim::MultipleAttachmentsMethods
        include WithGivenConsents

        attr_reader :form, :offer

        def initialize(form, offer)
          @form = form
          @offer = offer
          @questionnaire = offer.questionnaire
        end

        def call
          @answers = []
          return broadcast(:invalid) if form.invalid?
          return broadcast(:invalid) if answer_questionnaire == :invalid

          transaction do
            @offer_application = create_offer_application!
            create_offer_application_languages
            create_offer_application_positions
            @answers.each do |answer|
              Decidim::Volunteering::Offers::OfferApplicationAnswer.create!(
                offer_application: @offer_application,
                forms_answer: answer
              )
            end

            send_notification_to_organizers
          end

          broadcast(:ok)
        end

        private

        def answer_questionnaire
          return unless form.questionnaire

          @main_form = @form
          @errors = nil

          Decidim::Forms::Response.transaction(requires_new: true) do
            form.questionnaire.responses.each do |form_answer|
              answer = Decidim::Forms::Response.new(
                user: current_user,
                questionnaire: @questionnaire,
                question: form_answer.question,
                body: form_answer.body,
                session_token: form.context.session_token,
                ip_hash: form.context.ip_hash
              )
              @answers << answer

              build_choices(answer, form_answer)

              answer.save!

              next unless form_answer.question.has_attachments?

              # The attachments module expects `@form` to be the form with the
              # attachments
              @form = form_answer
              @attached_to = answer

              build_attachments

              if attachments_invalid?
                @errors = true
                next
              end

              create_attachments if process_attachments?
              attachment_cleanup!
            end

            @form = @main_form
            raise ActiveRecord::Rollback if @errors
          end
        end

        def build_choices(answer, form_answer)
          use_position = form_answer.sorting?

          form_answer.selected_choices.each_with_index do |choice, idx|
            choice_position = use_position ? choice.position.presence || idx : choice.position
            answer.choices.build(
              body: choice.body,
              custom_body: choice.custom_body,
              decidim_response_option_id: choice.response_option_id,
              decidim_question_matrix_row_id: choice.matrix_row_id,
              position: choice_position
            )
          end
        end

        def create_offer_application!
          Decidim.traceability.create!(
            OfferApplication,
            form.current_user,
            attributes,
            extra_log_attributes
          )
        end

        def create_offer_application_languages
          return unless defined?(form.languages)

          form.languages.reject(&:deleted).each do |language|
            Decidim::Volunteering::Offers::OfferApplicationLanguage.create!({ decidim_volunteering_language_id: language.language,
                                                                              decidim_volunteering_language_proficiency_level_id: language.language_proficiency_level, offer_application: @offer_application })
          end
        end

        def create_offer_application_positions
          return unless defined?(form.offer_positions) && form.offer_positions.present?

          form.offer_positions.each do |position|
            next if position.blank?
            Decidim::Volunteering::Offers::OfferApplicationPosition.create!({ decidim_volunteering_offer_position_id: position,
                                                                              decidim_volunteering_offer_application_id: @offer_application.id })
          end
        end

        def attributes
          base_attributes = {
            application_status: form.application_status,
            application_type: form.application_type,
            decidim_user_id: form.current_user&.id,
            decidim_volunteering_offer_id: offer.id,
            given_consents:
          }

          if form.application_type.to_sym == :individual && form.offer_positions.present?
            positions = Decidim::Volunteering::Position.where(id: form.offer_positions.compact_blank).select(:title).pluck(:title)
            base_attributes.merge!(application_data: { positions: })
          end

          if form.application_type.to_sym == :individual
            base_attributes.merge(individual_offer_attributes)
          else
            base_attributes.merge(group_offer_attributes)
          end
        end

        def consents
          return individual_consents if form.application_type.to_sym == :individual

          group_consents
        end

        def individual_consents
          if current_user&.additional_data&.is_adult
            return {
              consent_individual_adult_1: form.consent_individual_adult_1,
              consent_individual_adult_2: form.consent_individual_adult_2
            }
          end

          {
            consent_individual_minor_1: form.consent_individual_minor_1,
            consent_individual_minor_2: form.consent_individual_minor_2
          }
        end

        def group_consents
          {
            consent_group_1: form.consent_group_1,
            consent_group_2: form.consent_group_2
          }
        end

        def individual_offer_attributes
          {
            first_name: form.first_name,
            last_name: form.last_name,
            pesel: form.pesel,
            birth_date: form.birth_date,
            phone_number: form.phone_number,
            email: form.email,
            street_name: form.street_name,
            building_no: form.building_no,
            apartment_no: form.apartment_no,
            postal_code: form.postal_code,
            city: form.city
          }
        end

        def group_offer_attributes
          {
            application_status: Decidim::Volunteering::Offers::OfferApplication::ApplicationStatusType::SUBMITTED,
            contact_first_name: form.contact_first_name,
            contact_last_name: form.contact_last_name,
            contact_phone_no: form.contact_phone_no,
            contact_email: form.contact_email,
            institution_name: form.family_group_selected? ? "" : form.institution_name,
            group_size: form.group_size,
            group_volunteer_min_age: form.group_volunteer_min_age,
            group_volunteer_max_age: form.group_volunteer_max_age
          }
        end

        def extra_log_attributes
          {
            offer: {
              id: offer.id,
              title: offer.title
            },
            volunteer: {
              id: form.current_user&.id,
              first_name: form.current_user&.additional_data&.first_name,
              last_name: form.current_user&.additional_data&.last_name,
            }
          }
        end

        def send_notification_to_organizers
          # Get all organizers for this offer's institution who want to receive notifications
          organizers = Decidim::Volunteering::NotificationHelper.users_with_notification(
            offer.organization,
            :organizer,
            :email_oferta_zgloszenie_o_org,
            default_value: true
          ).joins(:additional_data).where(
            decidim_volunteering_user_additional_data: { volunteering_institution_id: offer.decidim_volunteering_institution_id }
          )

          organizers.find_each do |organizer|
            # Send email notification
            Decidim::Volunteering::Offers::Admin::VerificationOfferMailer
              .send_new_application_to_organizer(organizer, @offer_application)
              .deliver_later

            # Send in-app notification
            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.new_offer_application",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::NewOfferApplicationEvent,
              resource: @offer_application,
              affected_users: [organizer],
              force_send: true
            )
          end

          send_notification_to_volunteer
        end

        def send_notification_to_volunteer
          # Send confirmation email to volunteer if they have notification enabled
          user = @offer_application.user

          # Check notification setting for volunteer (default: enabled)
          should_send = if user
                          Decidim::Volunteering::NotificationHelper.user_wants_notification?(
                            user,
                            :email_oferta_zgloszenie_o,
                            default_value: true
                          )
                        else
                          # For group applications without associated user, always send to contact email
                          true
                        end

          if should_send
            Decidim::Volunteering::Offers::ApplicationReceivedMailer
              .send_application_received_email_to_volunteer(@offer_application)
              .deliver_later
          end
        end
      end
    end
  end
end
