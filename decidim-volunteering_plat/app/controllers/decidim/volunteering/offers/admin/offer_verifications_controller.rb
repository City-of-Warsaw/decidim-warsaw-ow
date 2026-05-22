# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferVerificationsController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper Decidim::VolunteeringPlat::DataFormattingHelper
          helper Decidim::Volunteering::Offers::Admin::OffersHelper

          before_action :check_permissions
          before_action :check_offer_modifiable, only: [:approve, :reject, :remove]

          helper_method :offer, :offers, :institution, :has_changes_to_compare?, :main_offer_for_status_display

          def show
            @scope = "decidim.admin.volunteering.offer_verification"
            @form = form(ModifyOfferModalForm).instance

            render layout: "decidim/admin/offers_verification/offer_verification"
          end

          ## render view offer
          def show_details
            current_offer = Decidim::Volunteering::Offer.find(params[:offer_verification_id] || params[:id])

            # Redirect to edit mode if offer is draft
            if current_offer.status_draft?
              redirect_to edit_offer_path(current_offer)
              return
            end

            # Find the main offer (parent) and revision offer
            @main_offer, @revision_offer = determine_offer_versions(current_offer)

            # Always show standard view first
            @offer = current_offer_for_display

            @form = form(ModifyOfferModalForm).instance
            render :show, layout: "decidim/admin/offers/offer"
          end

          ## render comparison view for changes
          def compare_changes
            current_offer = Decidim::Volunteering::Offer.find(params[:offer_verification_id] || params[:id])

            # Find the main offer (parent) and revision offer
            @main_offer, @revision_offer = determine_offer_versions(current_offer)

            # Show comparison if revision is available
            if @revision_offer.present?
              @diff_data = Decidim::Volunteering::Offers::DiffRenderer.new(@revision_offer).diff
              render :compare_versions, layout: "decidim/admin/offers/offer"
            else
              redirect_to details_offer_path(current_offer), alert: t("no_changes_to_compare", scope: "decidim.admin.volunteering.offer_verification")
            end
          end

          def show_institution_data
            render :show_institution_data, layout: false
          end

          def approve
            @form = form(ModifyOfferModalForm).from_params(params)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)
            @offer ||= Decidim::Volunteering::Offer.find(params[:offer_verification_id])
            Decidim::Volunteering::Offers::Admin::ApproveOffer.call(@form, @questionnaire_form, @offer, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offer_verification.approve")
                redirect_to offer_verifications_path
              end
              on(:invalid) do |error|
                flash.now[:alert] = I18n.t("error.#{error}", scope: "decidim.admin.volunteering.offer_verification.approve")
                render :show
              end
            end
          end

          def reject
            @form = form(ModifyOfferModalForm).from_params(params)
            @offer ||= Decidim::Volunteering::Offer.find(params[:offer_verification_id])
            Decidim::Volunteering::Offers::Admin::RejectOffer.call(@form, @offer, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offer_verification.reject")
                redirect_to offer_verifications_path
              end
              on(:invalid) do |error|
                flash.now[:alert] = I18n.t("error.#{error}", scope: "decidim.admin.volunteering.offer_verification.reject")
                render :show
              end
            end
          end

          def remove
            @form = form(ModifyOfferModalForm).from_params(params)
            @offer ||= Decidim::Volunteering::Offer.find(params[:offer_verification_id])
            Decidim::Volunteering::Offers::Admin::RemoveOffer.call(@form, @offer, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offer_verification.remove")
                redirect_to offer_verifications_path
              end
              on(:invalid) do |error|
                flash.now[:alert] = I18n.t("error.#{error}", scope: "decidim.admin.volunteering.offer_verification.remove")
                render :show
              end
            end
          end

          def changes
            @offer ||= current_offer_for_display
            @offer_changes ||= Decidim::Volunteering::OfferVersion.where(item_id: params[:offer_verification_id]).order(:item_id => :asc)
          end

          private

          def check_permissions
            ## organizer from the same institution can view offer details and compare changes
            if action_name.in?(%w[show_details compare_changes])
              current_offer = Decidim::Volunteering::Offer.find(params[:offer_verification_id] || params[:id])

              # Get the main offer (parent) for permission check
              main_offer = if current_offer.status == "revision" && current_offer.parent_offer.present?
                             current_offer.parent_offer
                           else
                             current_offer
                           end

              offer_institution_id = main_offer.decidim_volunteering_institution_id
              unless current_user.organizer? && current_user.additional_data.volunteering_institution_id == offer_institution_id
                enforce_permission_to(:manage, :offers_verification)
              end
            else
              enforce_permission_to(:manage, :offers_verification)
            end
          end

          def offer
            @offer ||= current_offer_for_display
          end

          def current_offer_for_display
            @current_offer_for_display ||= begin
                                             main_offer = Decidim::Volunteering::Offer.find(params[:offer_verification_id] || params[:id])

                                             # Both admins and organizers see the revision offer if it exists and has changes
                                             # This allows organizers to see their draft edits on the details page
                                             if main_offer.status_changes_required? ||
                                                main_offer.status_published_changes_required? ||
                                                main_offer.status_verifying? ||
                                                main_offer.status_published_verifying?
                                               revision_offer = find_revision_offer(main_offer)
                                               revision_offer || main_offer
                                             else
                                               main_offer
                                             end
                                           end
          end

          def find_revision_offer(main_offer)
            main_offer.drafts.find_by(status: "revision")
          end

          def determine_offer_versions(current_offer)
            # If current offer is a revision (draft), find its parent
            if current_offer.status == "revision" && current_offer.parent_offer.present?
              main_offer = current_offer.parent_offer
              revision_offer = current_offer
            else
              # Current offer is the main offer, look for its revision draft
              main_offer = current_offer
              revision_offer = find_revision_offer(main_offer)
            end

            [main_offer, revision_offer]
          end

          def offers
            @offers ||= AdminVerificationOffers.query
          end

          def institution
            @institution ||= Decidim::Volunteering::Institutions::Institution
                               .joins(:offers)
                               .select(:name, :short_name, :phone_number, :email)
                               .find_by(offers: { id: params[:offer_verification_id] })
          end

          def has_changes_to_compare?(offer)
            main_offer, revision_offer = determine_offer_versions(offer)

            return false unless revision_offer.present?

            has_verification_changes = main_offer.status_published_verifying? ||
                                       main_offer.status_published_changes_required? ||
                                       main_offer.status_verifying? ||
                                       main_offer.status_changes_required?

            # Admin always has access, organizer needs to be from same institution
            has_admin_access = current_user.admin?

            is_organizer_from_same_institution = current_user.organizer? &&
                                                 current_user.additional_data&.volunteering_institution_id == main_offer.decidim_volunteering_institution_id

            has_verification_changes && (has_admin_access || is_organizer_from_same_institution)
          end

          def main_offer_for_status_display
            @main_offer_for_status_display ||= begin
                                                 current_offer = Decidim::Volunteering::Offer.find(params[:offer_verification_id] || params[:id])

                                                 # Always return the main offer (parent) for status display
                                                 if current_offer.status == "revision" && current_offer.parent_offer.present?
                                                   current_offer.parent_offer
                                                 else
                                                   current_offer
                                                 end
                                               end
          end
        end
      end
    end
  end
end
