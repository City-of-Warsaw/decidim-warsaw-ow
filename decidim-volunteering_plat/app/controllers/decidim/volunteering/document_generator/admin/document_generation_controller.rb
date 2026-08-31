# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Controller for handling document generation from templates
        class DocumentGenerationController < Decidim::Admin::ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::OfferBreadcrumbs

          helper Decidim::Volunteering::DocumentGenerator::Admin::ApplicationHelper
          helper Decidim::VolunteeringPlat::TagsHelper

          helper_method :position_select_options, :task_team_select_options, :template, :volunteer_select_options

          # Query aliases for better readability
          AvailableVolunteersQuery = Decidim::Volunteering::DocumentGenerator::Admin::AvailableVolunteersQuery
          VolunteerStatsQuery = Decidim::Volunteering::DocumentGenerator::Admin::VolunteerStatsQuery

          layout "decidim/admin/offers/offer"

          helper_method :template, :offer, :available_volunteers, :available_task_teams, :available_positions,
                        :volunteers_count_for_task_team, :volunteers_count_for_position,
                        :accepted_volunteers_count, :rejected_volunteers_count

          def new
            Rails.logger.debug "Checking permissions for document generation. User: #{current_user&.id}, Offer: #{offer&.id}"
            enforce_permission_to(:create, :document_generation, context: { offer: offer })
            @form = form(DocumentGenerationForm).instance
            @form.template_id = params[:template_id]
          end

          def create
            enforce_permission_to(:create, :document_generation, context: { offer: offer })
            @form = form(DocumentGenerationForm).from_params(params)

            GenerateDocuments.call(@form, template, current_user, offer) do
              on(:ok) do |generated_documents|
                flash[:notice] = I18n.t("document_generation.create.success",
                                        scope: "decidim.admin.document_generator",
                                        count: generated_documents.count)
                redirect_to generated_documents_templates_path
              end

              on(:partial_success) do |result|
                flash[:notice] = build_partial_success_message(result)
                redirect_to generated_documents_templates_path
              end

              on(:work_card_validation_failed) do |validation_result|
                flash.now[:alert] = build_work_card_validation_message(validation_result)
                render :new
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("document_generation.create.error", scope: "decidim.admin.document_generator")
                render :new
              end
            end
          end

          def recipients_preview
            enforce_permission_to(:create, :document_generation, context: { offer: offer })

            preview = DocumentGenerationRecipientsPreviewService.call(
              offer: offer,
              application_status: preview_params[:application_status],
              position_ids: preview_params[:position_ids],
              task_team_ids: preview_params[:task_team_ids]
            )

            render json: preview
          end

          private

          def preview_params
            params.permit(:application_status, position_ids: [], task_team_ids: [])
          end

          def template
            @template ||= begin
                            template_id = params[:template_id] || params.dig(:document_generation, :template_id)
                            Decidim::Volunteering::DocumentGenerator::DocumentTemplate
                              .where(organization: current_organization)
                              .find(template_id)
                          end
          end

          def available_volunteers
            @available_volunteers ||= AvailableVolunteersQuery.new(offer).query
          end

          def available_task_teams
            @available_task_teams ||= offer&.task_teams&.order(:name) || []
          end

          def available_positions
            @available_positions ||= offer&.positions&.order(:title) || []
          end

          def volunteers_count_for_task_team(task_team)
            volunteer_stats_query.volunteers_count_for_task_team(task_team)
          end

          def volunteers_count_for_position(position)
            volunteer_stats_query.volunteers_count_for_position(position)
          end

          def accepted_volunteers_count
            volunteer_stats_query.accepted_volunteers_count
          end

          def rejected_volunteers_count
            volunteer_stats_query.rejected_volunteers_count
          end

          def position_select_options
            available_positions.collect { |position| [translated_attribute(position.title), position.id] }
          end

          def task_team_select_options
            available_task_teams.collect { |task_team| [task_team.name, task_team.id] }
          end

          def volunteer_select_options
            available_volunteers.collect do |volunteer|
              ["#{volunteer.user.additional_data&.first_name} #{volunteer.user.additional_data&.last_name}", volunteer.id]
            end
          end

          def volunteer_stats_query
            @volunteer_stats_query ||= VolunteerStatsQuery.new(offer)
          end

          def build_work_card_validation_message(validation_result)
            recipients_without_cards = validation_result[:failed_recipients]

            base_message = I18n.t("document_generation.create.work_card_validation_failed",
                                  scope: "decidim.admin.document_generator")

            names_list = recipients_without_cards.map { |recipient| recipient[:full_name] }.join(", ")

            "#{base_message} #{I18n.t("document_generation.create.missing_work_cards_for",
                                      scope: "decidim.admin.document_generator",
                                      names: names_list)}"
          end

          def build_partial_success_message(result)
            success_count = result[:successful_recipients].count
            failed_count = result[:failed_recipients].count
            total_count = success_count + failed_count

            # Base message about counts
            message = I18n.t("document_generation.create.partial_success",
                             scope: "decidim.admin.document_generator",
                             success_count: success_count,
                             total: total_count)

            # Always list who failed (this is the most important info for organizer)
            if result[:failed_recipients].any?
              failed_names = result[:failed_recipients].map { |r| r[:full_name] }.join(", ")
              message += " #{I18n.t("document_generation.create.missing_work_cards_for",
                                    scope: "decidim.admin.document_generator",
                                    names: failed_names)}"
            end

            # Optionally list successful ones if not too many
            if result[:successful_recipients].any? && result[:successful_recipients].count <= 10
              successful_names = result[:successful_recipients].map { |r| r[:full_name] }.join(", ")
              message += " #{I18n.t("document_generation.create.generated_for",
                                    scope: "decidim.admin.document_generator",
                                    names: successful_names)}"
            end

            message
          end
        end
      end
    end
  end
end
