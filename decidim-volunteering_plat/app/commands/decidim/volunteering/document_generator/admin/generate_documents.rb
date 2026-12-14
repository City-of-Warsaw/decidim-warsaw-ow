# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Command to generate documents from templates for selected recipients
        class GenerateDocuments < Decidim::Command
          def initialize(form, template, user, offer)
            @form = form
            @template = template
            @user = user
            @offer = offer
          end

          def call
            return broadcast(:invalid) if form.invalid?
            return broadcast(:invalid) unless template.present?

            @generated_documents = []
            @failed_recipients = []
            @successful_recipients = []

            # Check if template uses work hours placeholders
            if template_uses_work_hours_placeholders?
              partition_result = partition_recipients_by_work_cards
              valid_recipients = partition_result[:valid_recipients]
              @failed_recipients = partition_result[:failed_recipients]
            else
              valid_recipients = recipients
            end

            # Generate documents for valid recipients
            transaction do
              valid_recipients.each do |recipient|
                generated_document = create_generated_document_for(recipient)
                @generated_documents << generated_document
                @successful_recipients << {
                  user: recipient.user,
                  application: recipient,
                  full_name: user_full_name(recipient.user)
                }
              end
            end

            # Send notifications to recipients
            send_document_generated_notifications(@generated_documents)

            # Determine broadcast result
            if @failed_recipients.any? && @successful_recipients.any?
              broadcast(:partial_success, {
                generated_documents: @generated_documents,
                successful_recipients: @successful_recipients,
                failed_recipients: @failed_recipients
              })
            elsif @failed_recipients.any? && @successful_recipients.empty?
              broadcast(:work_card_validation_failed, {
                failed_recipients: @failed_recipients
              })
            else
              broadcast(:ok, @generated_documents)
            end
          rescue StandardError => e
            Rails.logger.error "Document generation failed: #{e.message}"
            broadcast(:invalid)
          end

          private

          attr_reader :form, :template, :user, :offer

          def recipients
            @recipients ||= if form.criteria_mode_selected?
                              DocumentGenerationRecipientsQuery.call(
                                offer: offer,
                                application_status: form.application_status,
                                position_ids: form.position_ids,
                                task_team_ids: form.task_team_ids
                              )
                            elsif form.people_mode_selected?
                              offer.applications
                                   .includes(:user)
                                   .where(decidim_user_id: Array(form.volunteer_ids).compact_blank)
                                   .then do |applications|
                                     Decidim::Volunteering::Offers::OfferApplicationNameOrder
                                       .order_relation(applications, attribute: :first_name, secondary: :last_name)
                                       .includes(:user)
                                   end
                            else
                              offer.applications.none
                            end
          end

          def create_generated_document_for(application)
            generated_document = Decidim::Volunteering::DocumentGenerator::GeneratedDocument.create!(
              template: template,
              generated_by: user,
              organization: template.organization,
              offer: offer,
              application: application,
              generated_at: Time.current,
              visible_to_volunteers: form.visible_to_volunteers,
              valid_until: form.expiry_date
            )

            # Create data snapshot for placeholders
            generated_document.create_snapshots!
            
            generated_document
          end

          def template_uses_work_hours_placeholders?
            return false unless template&.content.present?
            
            content_text = if template.content.is_a?(Hash)
              template.content.values.join(" ")
            else
              template.content.to_s
            end
            
            content_text.include?("[Liczba_godzin]") || content_text.include?("[Daty_zaangażowania]")
          end

          def partition_recipients_by_work_cards
            valid_recipients = []
            failed_recipients = []
            
            recipients.each do |application|
              user = application.user
              
              # Check if user has approved work cards for this offer
              work_cards = Decidim::Volunteering::WorkCard
                          .where(
                            application:,
                            decidim_volunteering_offer_id: offer.id
                          )
                          .final
              
              if work_cards.any?
                valid_recipients << application
              else
                failed_recipients << {
                  user: user,
                  application: application,
                  full_name: user_full_name(user)
                }
              end
            end
            
            {
              valid_recipients: valid_recipients,
              failed_recipients: failed_recipients
            }
          end

          def user_full_name(user)
            additional_data = user.additional_data
            if additional_data&.first_name.present? && additional_data&.last_name.present?
              "#{additional_data.first_name} #{additional_data.last_name}".strip
            else
              user.name || I18n.t("unknown_user", scope: "decidim.volunteering.document_generator")
            end
          end

          def send_document_generated_notifications(generated_documents)
            # Only send notifications for documents that are visible to volunteers
            visible_documents = generated_documents.select(&:visible_to_volunteers)
            return if visible_documents.empty?

            # Group documents by user to send one notification per user
            documents_by_user = visible_documents.group_by { |doc| doc.application&.user }.compact

            documents_by_user.each do |user, user_documents|
              next unless user

              # Get document name from first document (they share the same template)
              document_name = user_documents.first.display_name || 
                             template.name[I18n.locale.to_s] || 
                             template.name.values.first

              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.new_offer_file",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::NewOfferFileEvent,
                resource: offer,
                affected_users: [user],
                extra: {
                  file_name: document_name,
                  offer_title: offer.title,
                  document_count: user_documents.count
                }
              )
            end
          end
        end
      end
    end
  end
end
