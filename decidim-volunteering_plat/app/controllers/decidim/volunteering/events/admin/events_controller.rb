# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class EventsController < Decidim::Volunteering::Events::Admin::ApplicationController
          layout "decidim/admin/events"

          include EventsBreadcrumbs
          include Filterable
          include Decidim::Forms::Admin::Concerns::HasQuestionnaire
          include Paginable

          helper EventHelper
          helper Decidim::Forms::Extended::Admin::FormHelper
          helper Decidim::VolunteeringPlat::TagsHelper

          helper_method :event, :blank_event_sponsorship, :registration_method_options, :published_at_options, :questionnaire, :questions_limit

          def questions_limit = Decidim::Volunteering::Event::QUESTIONS_LIMIT

          def index
            enforce_permission_to :enter, :volunteering_events
            @events = filtered_collection
          end

          def new
            enforce_permission_to(:create, :volunteering_events)
            @form = form(Decidim::Volunteering::Events::Admin::EventForm).instance
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).instance
          end

          def create
            enforce_permission_to(:create, :volunteering_events)
            @form = form(Decidim::Volunteering::Events::Admin::EventForm).from_params(params)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)

            Decidim::Volunteering::Events::Admin::CreateEvent.call(@form, @questionnaire_form, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("events.create.success", scope: "decidim.admin")
                redirect_to events_path
              end

              on(:invalid) do
                flash[:alert] = I18n.t("events.create.error", scope: "decidim.admin")
                render :new
              end
            end
          end

          def participants
            enforce_permission_to :enter, :volunteering_events
            @event = Decidim::Volunteering::Event.find(params[:id])
            @participants = paginate(@event.applications)
            @total_count = @participants.total_count
          end

          def send_message_to_selected
            enforce_permission_to(:enter, :volunteering_events, event: event)

            participants = if params[:apply_to_all] == "true"
                               event.applications
                             else
                               participant_ids = params[:participant_ids]

                               if participant_ids.blank?
                                 flash[:alert] = I18n.t("no_participants_selected", scope: "decidim.admin.volunteering.events")
                                 redirect_to event_participants_path(event) and return
                               end

                               participant_ids = participant_ids.split(",") if participant_ids.is_a?(String)
                               Decidim::Volunteering::Events::EventApplication.where(id: participant_ids)
                             end

            if participants.empty?
              flash[:alert] = I18n.t("no_participants_selected", scope: "decidim.admin.volunteering.events")
              redirect_to event_participants_path(event) and return
            end

            recipient_ids = participants.pluck(:decidim_user_id).join(',')
            return_url = event_participants_path(event)

            redirect_to new_event_event_message_path(event,
                                                     recipient_ids: recipient_ids,
                                                     scope: 'event',
                                                     scope_id: event.id,
                                                     tab: :sent,
                                                     return_to: return_url)
          end

          def send_message_to_user
            enforce_permission_to(:enter, :volunteering_events, event: event)
            participant = Decidim::Volunteering::Events::EventApplication.find(params[:participant_id])
            return_url = event_participants_path(event)

            redirect_to new_event_event_message_path(event,
                                                     recipient_ids: participant.decidim_user_id,
                                                     scope: 'event',
                                                     scope_id: event.id,
                                                     tab: :sent,
                                                     return_to: return_url)
          end

          def export_participants
            enforce_permission_to(:enter, :volunteering_events, event: event)

            form = Decidim::Volunteering::Events::Admin::ExportEventParticipantsForm.from_params(
              export_type: params[:export_type],
              format: params[:format]&.downcase,
              selected_ids: params[:selected_ids]
            )

            Decidim::Volunteering::Events::Admin::ExportEventParticipants.call(event, form) do
              on(:ok) do |export_data|
                send_data export_data[:content],
                          filename: export_data[:filename],
                          type: export_data[:content_type],
                          disposition: 'attachment'
              end

              on(:no_data) do
                flash[:alert] = t("no_data", scope: "decidim.volunteering.events.participants.export")
                redirect_back(fallback_location: event_participants_path(event))
              end

              on(:error) do
                flash[:alert] = t("error", scope: "decidim.volunteering.events.participants.export")
                redirect_back(fallback_location: event_participants_path(event))
              end

              on(:invalid) do
                flash[:alert] = t("invalid", scope: "decidim.volunteering.events.participants.export")
                redirect_back(fallback_location: event_participants_path(event))
              end
            end
          end

          def edit
            enforce_permission_to(:update, :volunteering_events, event:)
            @form = form(Decidim::Volunteering::Events::Admin::EventForm).from_model(event)
            @questionnaire_form = initialize_questionnaire_form(event)
            render layout: "decidim/admin/event"
          end

          def update
            enforce_permission_to(:update, :volunteering_events, event:)
            @form = form(Decidim::Volunteering::Events::Admin::EventForm).from_params(params, event:)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)

            Decidim::Volunteering::Events::Admin::UpdateEvent.call(@form, @questionnaire_form, event) do
              on(:ok) do
                flash[:notice] = I18n.t("events.update.success", scope: "decidim.admin")
                redirect_to events_path
              end

              on(:invalid) do
                flash[:alert] = I18n.t("events.update.error", scope: "decidim.admin")
                render :edit, layout: "decidim/admin/event"
              end
            end
          end

          def destroy
            enforce_permission_to(:destroy, :volunteering_events, event:)
            Decidim::Volunteering::Events::Admin::DestroyEvent.call(event, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("events.delete.success", scope: "decidim.admin")
              end

              on(:invalid) do
                flash[:alert] = I18n.t("events.delete.error", scope: "decidim.admin")
              end

              redirect_to events_path
            end
          end

          private

          def answer_options_url(params)
            nil
          end

          def blank_event_sponsorship
            @blank_event_sponsorship ||= Decidim::Volunteering::Events::Admin::EventSponsorshipForm.new
          end

          def event
            @event ||= if params[:id].present?
                         Decidim::Volunteering::Event.find(params[:id])
                       else
                         Decidim::Volunteering::Event.new
                       end
          end

          def events
            @events ||= Decidim::Volunteering::Events::Admin::ManagableEvents.for(current_user)
          end

          def questionnaire
            @questionnaire ||= @event&.questionnaire || Decidim::Forms::Questionnaire.new
          end

          def initialize_questionnaire_form(model = nil)
            return form(Decidim::Forms::Admin::QuestionnaireForm).from_model(event.questionnaire) if model&.questionnaire

            form(Decidim::Forms::Admin::QuestionnaireForm).instance
          end
        end
      end
    end
  end
end
