# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class TaskTeamsController < ApplicationController

          include Decidim::Paginable
          helper Decidim::VolunteeringPlat::DataFormattingHelper
          helper Decidim::VolunteeringPlat::TagsHelper
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::VolunteerLimits
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper_method :all_task_team_members, :offer, :offer_applicants, :task_team, :task_team_members, :task_teams, :get_user_data_for_application, :task_teams_limit_reached?

          layout "decidim/admin/offers/offer"

          before_action :check_offer_modifiable, only: [:new, :create, :edit, :update, :destroy, :remove_assignment, :send_message_to_selected, :send_message_to_members, :send_message_to_user]

          def index
            enforce_permission_to(:manage, :offer_task_teams, offer:)
            @task_teams = task_teams
          end

          def show
            enforce_permission_to(:manage, :offer_task_teams, offer:)
          end

          def new
            enforce_permission_to(:manage, :offer_task_teams, offer:)

            if task_teams_limit_reached?
              flash[:alert] = I18n.t("max_task_teams_reached", scope: "decidim.admin.volunteering.offers.task_teams", max: MAX_TASK_TEAMS_PER_OFFER)
              redirect_to offer_task_teams_path(offer)
              return
            end

            @form = form(Decidim::Volunteering::Offers::Admin::OfferTaskTeamForm).instance
          end

          def create
            enforce_permission_to(:manage, :offer_task_teams, offer:)

            @form = form(Decidim::Volunteering::Offers::Admin::OfferTaskTeamForm).from_params(params, offer_id: params[:offer_id])

            Decidim::Volunteering::Offers::Admin::CreateOfferTaskTeam.call(@form, offer) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.task_teams.create")
                redirect_to offer_task_teams_path(offer)
              end

              on(:ok_with_skipped) do |task_team, skipped_count, assigned_count|
                flash[:warning] = I18n.t("success_with_skipped", scope: "decidim.admin.volunteering.offers.task_teams.create",
                                         assigned: assigned_count, skipped: skipped_count)
                redirect_to offer_task_teams_path(offer)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.task_teams.create")
                render :new
              end
            end
          end

          def edit
            enforce_permission_to(:manage, :offer_task_teams, offer:)

            @form = form(Decidim::Volunteering::Offers::Admin::OfferTaskTeamForm).from_model(task_team)
          end

          def update
            enforce_permission_to(:manage, :offer_task_teams, offer:)

            @form = form(Decidim::Volunteering::Offers::Admin::OfferTaskTeamForm).from_params(params, task_team_id: params[:id], offer_id: params[:offer_id])

            Decidim::Volunteering::Offers::Admin::UpdateOfferTaskTeam.call(@form, task_team) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.task_teams.update")
                redirect_to offer_task_teams_path(offer)
              end

              on(:ok_with_skipped) do |task_team, skipped_count, assigned_count|
                flash[:warning] = I18n.t("success_with_skipped", scope: "decidim.admin.volunteering.offers.task_teams.update",
                                         assigned: assigned_count, skipped: skipped_count)
                redirect_to offer_task_teams_path(offer)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.task_teams.update")
                render :edit
              end
            end
          end

          def destroy
            enforce_permission_to(:manage, :offer_task_teams, offer:)

            Decidim::Volunteering::Offers::Admin::DestroyOfferTaskTeam.call(task_team, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.task_teams.destroy")
                redirect_to offer_task_teams_path(offer)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.task_teams.destroy")
                redirect_to offer_task_teams_path(offer)
              end
            end
          end

          def remove_assignment
            enforce_permission_to(:manage, :offer_task_teams, offer:)

            member = OfferTaskTeamMember.find(params[:member_id])

            TaskTeams::Admin::RemoveTaskTeamAssignment.call(task_team, member, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.task_teams.remove_assignment")
                redirect_to offer_task_team_path(offer, task_team)
              end
              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.task_teams.remove_assignment")
                redirect_to offer_task_team_path(offer, task_team)
              end
            end
          end

          def send_message_to_selected
            enforce_permission_to(:manage, :offer_task_teams, offer:)

            member_ids = params[:member_ids]

            if member_ids.blank?
              flash[:alert] = I18n.t("no_members_selected", scope: "decidim.admin.volunteering.offers.task_teams")
              redirect_to offer_task_team_path(offer, task_team) and return
            end

            members = Decidim::Volunteering::Offers::OfferTaskTeamMember.where(id: member_ids)

            recipient_ids = members.pluck(:decidim_user_id).join(',')
            return_url = offer_task_team_path(offer, task_team)

            redirect_to new_offer_message_path(offer,
                                               recipient_ids: recipient_ids,
                                               scope: 'task_team',
                                               scope_id: task_team.id,
                                               tab: :sent,
                                               return_to: return_url)
          end

          def send_message_to_members
            enforce_permission_to(:manage, :offer_task_teams, offer:)
            member_ids = params[:member_ids]
            members = Decidim::Volunteering::Offers::OfferTaskTeamMember.where(id: member_ids)
            recipient_ids = members.pluck(:decidim_user_id).join(',')
            return_url = offer_task_team_path(offer, task_team)

            redirect_to new_offer_message_path(offer,
                                               recipient_ids: recipient_ids,
                                               scope: 'task_team',
                                               scope_id: task_team.id,
                                               tab: :sent,
                                               return_to: return_url)
          end

          def send_message_to_user
            enforce_permission_to(:manage, :offer_task_teams, offer:)
            member = Decidim::Volunteering::Offers::OfferTaskTeamMember.find(params[:member_id])
            return_url = offer_task_team_path(offer, task_team)

            redirect_to new_offer_message_path(offer,
                                               recipient_ids: member.decidim_user_id,
                                               scope: 'task_team',
                                               scope_id: task_team.id,
                                               tab: :sent,
                                               return_to: return_url)
          end

          def export_members
            enforce_permission_to(:manage, :offer_task_teams, offer:)

            form = ExportTaskTeamMembersForm.from_params(
              export_type: params[:export_type],
              format: params[:format]&.downcase,
              selected_ids: params[:selected_ids]
            )

            ExportTaskTeamMembers.call(task_team, form) do
              on(:ok) do |export_data|
                send_data export_data[:content],
                          filename: export_data[:filename],
                          type: export_data[:content_type],
                          disposition: 'attachment'
              end

              on(:no_data) do
                flash[:alert] = t("no_data", scope: "decidim.volunteering.task_teams.export")
                redirect_back(fallback_location: offer_task_team_path(offer, task_team))
              end

              on(:error) do
                flash[:alert] = t("error", scope: "decidim.volunteering.task_teams.export")
                redirect_back(fallback_location: offer_task_team_path(offer, task_team))
              end

              on(:invalid) do
                flash[:alert] = t("invalid", scope: "decidim.volunteering.task_teams.export")
                redirect_back(fallback_location: offer_task_team_path(offer, task_team))
              end
            end
          end

          private

          def offer_applicants
            @offer_applicants ||= offer.applicants
                                       .left_outer_joins(:applications, :task_teams)
                                       .includes(:additional_data, :task_teams)
                                       .references(:additional_data)
                                       .where(applications: { application_status: :accepted, offer: })
                                       .where.not(id: current_user.id)
                                       .order("additional_data.last_name": :asc)

          end

          def task_team
            @task_team ||= Decidim::Volunteering::Offers::OfferTaskTeam.find(params[:id])
          end

          def task_team_members
            @members ||= paginate(all_task_team_members)
          end

          def task_teams
            @task_teams ||= paginate(offer.task_teams.order(name: :asc))
          end

          def all_task_team_members
            task_team.members
                     .includes(user: [{ applications: :offer_application_tags }, :additional_data])
                     .references(user: :additional_data)
                     .order(
                       leader: :desc,
                       "additional_data.last_name": :asc,
                       "additional_data.first_name": :asc
                     )
          end

          def get_user_data_for_application(decidim_user_id)
            Decidim::Volunteering::Accounts::UserAdditionalData.find_by(decidim_user_id:)
          end

          def task_teams_limit_reached?
            offer.task_teams.count >= MAX_TASK_TEAMS_PER_OFFER
          end

        end
      end
    end
  end
end
