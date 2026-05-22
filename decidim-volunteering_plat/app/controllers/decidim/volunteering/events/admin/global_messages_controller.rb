# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class GlobalMessagesController < ApplicationController
          layout "decidim/admin/events"

          def new
            enforce_permission_to(:enter, :volunteering_events)
            @form = form(Decidim::Volunteering::Events::Admin::GlobalMessageForm).instance
            @events = available_events
          end

          def create
            enforce_permission_to(:enter, :volunteering_events)
            @form = form(Decidim::Volunteering::Events::Admin::GlobalMessageForm).from_params(params)
            @events = available_events

            CreateGlobalMessage.call(@form, current_user) do
              on(:ok) do |messages|
                flash[:notice] = I18n.t("messages.create.success",
                                        count: messages.count,
                                        scope: "decidim.volunteering.events.admin")
                redirect_to events_path
              end

              on(:no_recipients) do
                flash.now[:alert] = I18n.t("messages.create.all_events_empty", scope: "decidim.volunteering.events.admin")
                render :new
              end

              on(:partial_success) do |messages, skipped_events|
                message_parts = []
                message_parts << I18n.t("messages.create.success", count: messages.count, scope: "decidim.volunteering.events.admin")
                if skipped_events.any?
                  skipped_titles = skipped_events.map { |event| event.title[I18n.locale.to_s].presence || event.title.values.first }
                  message_parts << I18n.t("messages.create.skipped_empty_events",
                                          skipped_events: skipped_titles.join(", "),
                                          scope: "decidim.volunteering.events.admin")
                end
                flash[:notice] = message_parts.join(" ")
                redirect_to events_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("messages.create.error", scope: "decidim.volunteering.events.admin")
                render :new
              end
            end
          end

          private

          def available_events
            @available_events ||= begin
              events_scope = Decidim::Volunteering::Event
                              .where(organization: current_organization)
                              .where(event_status: 'active')
                              .joins(:applications)
                              .group('decidim_volunteering_events.id')
                              .having('COUNT(decidim_volunteering_event_applications.id) > 0')
              
              # Only admins can send global messages to all events
              # Partners can only send messages to their own events
              if current_user.admin?
                events_scope.order(:title)
              elsif current_user.partner?
                events_scope.where(user: current_user).order(:title)
              else
                Decidim::Volunteering::Event.none
              end
            end
          end
        end
      end
    end
  end
end
