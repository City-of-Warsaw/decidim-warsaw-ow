# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OffersController < Decidim::Volunteering::Offers::Admin::ApplicationController
          include Decidim::ResourceHelper
          include Decidim::Volunteering::Offers::Admin::OffersExportable
          include Paginable
          include Decidim::AttachmentsHelper
          include Decidim::Volunteering::Offers::Admin::Filterable
          include Decidim::Volunteering::Offers::Admin::StatusBasedActionsProvider
          include Decidim::Forms::Admin::Concerns::HasQuestionnaire
          include OfferFormHelper

          layout "decidim/admin/offers/offers"

          helper OfferFormHelper
          helper Decidim::Volunteering::Offers::Admin::ApplicationHelper
          helper Decidim::Volunteering::Offers::Admin::OffersHelper
          helper Decidim::VolunteeringPlat::TagsHelper
          helper Decidim::Forms::Extended::Admin::FormHelper
          helper KnowledgeBase::KnowledgeBaseHelper

          before_action :check_manage_permissions
          before_action :check_institution_status, only: [
            :new, :create, :edit, :update, :destroy, :save_draft, :update_draft,
            :revert_to_draft, :edit_published, :update_published, :request_changes,
            :edit_expired, :publish_expired, :clone, :clone_offer
          ]
          before_action :check_offer_editable, only: [
            :edit, :update, :destroy, :save_draft, :update_draft, :revert_to_draft,
            :edit_published, :update_published, :request_changes, :edit_expired, :publish_expired
          ]

          add_breadcrumb_item_from_menu :admin_offer_menu, except: [:index, :new, :create, :save_draft]

          helper_method :blank_task, :blank_position, :blank_additional_requirement,
                        :blank_extra_benefit, :offer, :categories, :questionnaire, :questions_limit, :organizer_select_options,
                        :applied_filter?, :created_at_options, :status_options, :institution_options, :registration_method_options,
                        :request_changes_form, :editing_offer?, :show_status_filter?, :default_status_value

          def questions_limit = Decidim::Volunteering::Offer::QUESTIONS_LIMIT

          def index
            @volunteering_offers = filtered_collection
            @request_changes_form = form(Decidim::Volunteering::Offers::Admin::ModifyOfferModalForm).instance

            respond_to do |format|
              format.html
              format.json { render json: @volunteering_offers }
            end
          end

          def new
            @form = offer_form.from_params(default_params)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).instance
            @offer = nil # Ensure @offer is nil for new offers
          end

          def edit
            current_offer = current_offer_for_editing
            # Populate form with current offer data (revision offer when it exists)
            @form = offer_form.from_model(current_offer)
            @questionnaire_form = initialize_questionnaire_form(current_offer)
            @offer = current_offer

            render layout: "decidim/admin/offers/offer"
          end

          def create
            @form = offer_form.from_params(params)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)

            Decidim::Volunteering::Offers::Admin::CreateOffer.call(@form, @questionnaire_form) do
              on(:ok) do
                flash[:notice] = I18n.t("save.success", scope: "volunteering_plat.notices.crud")
                redirect_to offers_path
              end

              on(:invalid) do |reason|
                if reason == :institution_not_verified
                  flash.now[:alert] = I18n.t("offers.create.institution_not_verified", scope: "decidim.admin")
                else
                  puts @form.errors.full_messages
                  flash.now[:alert] = I18n.t("form_invalid", scope: "volunteering_plat.notices.crud")
                end
                render action: "new"
              end
            end
          end

          # Saves a new draft offer (bypasses validation)
          def save_draft
            @form = offer_form.from_params(params)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)

            Decidim::Volunteering::Offers::Admin::SaveDraftOffer.call(@form, @questionnaire_form) do
              on(:ok) do |draft_offer|
                flash[:notice] = I18n.t("decidim.volunteering.offers.admin.draft.saved")
                redirect_to offers_path
              end

              on(:invalid) do |reason|
                case reason
                when :institution_required
                  flash.now[:alert] = I18n.t("decidim.volunteering.offers.admin.draft.institution_required")
                when :no_fields_filled
                  flash.now[:alert] = I18n.t("decidim.volunteering.offers.admin.draft.no_fields_filled")
                when :institution_not_verified
                  flash.now[:alert] = I18n.t("offers.create.institution_not_verified", scope: "decidim.admin")
                else
                  flash.now[:alert] = I18n.t("form_invalid", scope: "volunteering_plat.notices.crud")
                end
                render action: "new"
              end
            end
          end

          # Updates an existing draft offer (bypasses validation)
          def update_draft
            @form = offer_form.from_params(params)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)

            # Store attachment management flags in form context for cleanup logic
            @form.context[:remove_photos] = params.dig('offer', 'remove_photos')
            @form.context[:remove_documents] = params.dig('offer', 'remove_documents')

            Decidim::Volunteering::Offers::Admin::UpdateDraftOffer.call(@form, offer, @questionnaire_form) do
              on(:ok) do |updated_offer|
                flash[:notice] = I18n.t("decidim.volunteering.offers.admin.draft.saved")
                redirect_to offers_path
              end

              on(:invalid) do |reason|
                case reason
                when :not_draft
                  flash[:alert] = I18n.t("decidim.volunteering.offers.admin.draft.not_draft")
                  redirect_to offers_path
                when :no_fields_filled
                  flash.now[:alert] = I18n.t("decidim.volunteering.offers.admin.draft.no_fields_filled")
                  render action: "edit"
                else
                  flash.now[:alert] = I18n.t("form_invalid", scope: "volunteering_plat.notices.crud")
                  render action: "edit"
                end
              end
            end
          end

          def update
            @form = offer_form.from_params(params)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)
            @form.parent_offer = offer.parent_offer || offer

            # Store attachment management flags in form context for cleanup logic
            @form.context[:remove_photos] = params.dig('offer', 'remove_photos')
            @form.context[:remove_documents] = params.dig('offer', 'remove_documents')

            @form.location_type = offer.location_type if @form.location_type.blank?
            @form.registration_method = offer.registration_method if @form.registration_method.blank?
            @form.recipients = offer.recipients if @form.recipients.compact_blank.blank?
            @form.recipients_type = (offer.recipients.member?("individuals") ? "individuals" : "groups") if @form.recipients_type.blank?
            @form.positions_enabled = offer.positions_enabled || false if @form.positions_enabled.nil?
            @form.modules_radio = (offer.modules_enabled? ? "yes_key" : "no_key") if @form.modules_radio.blank?
            @form.modules = offer.modules if structure_frozen?
            @form.volunteer_age = offer.volunteer_age if @form.volunteer_age.blank?

            Decidim::Volunteering::Offers::Admin::UpdateOffer.call(@form, offer, @questionnaire_form) do
              on(:ok) do
                flash[:notice] = I18n.t("update.success", scope: "decidim.admin.offers")
                redirect_to offers_path
              end

              on(:invalid) do |reason|
                if reason == :institution_not_verified
                  flash.now[:alert] = I18n.t("offers.update.institution_not_verified", scope: "decidim.admin")
                else
                  flash.now[:alert] = I18n.t("form_invalid", scope: "volunteering_plat.notices.crud")
                end
                render action: "edit"
              end
            end
          end

          def destroy
            Decidim::Volunteering::Offers::Admin::DestroyOffer.call(offer, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("destroy.success", scope: "volunteering_plat.notices.crud")
              end

              on(:invalid) do
                flash[:alert] = I18n.t("destroy.cannot", scope: "volunteering_plat.notices.crud")
              end

              redirect_to offers_path
            end
          end

          # Completely deletes a draft offer (not soft delete)
          def destroy_draft
            Decidim::Volunteering::Offers::Admin::DestroyDraftOffer.call(offer, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("destroy.success", scope: "volunteering_plat.notices.crud")
              end

              on(:invalid) do |reason|
                case reason
                when :not_draft
                  flash[:alert] = I18n.t("decidim.volunteering.offers.admin.draft.not_draft")
                when :not_authorized
                  flash[:alert] = I18n.t("destroy.cannot", scope: "volunteering_plat.notices.crud")
                else
                  flash[:alert] = I18n.t("destroy.cannot", scope: "volunteering_plat.notices.crud")
                end
              end

              redirect_to offers_path
            end
          end

          # Revert offer from verifying status back to draft (organizers only)
          def revert_to_draft
            @form = offer_form.from_params(params)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)

            # Store attachment management flags in form context for cleanup logic
            @form.context[:remove_photos] = params.dig('offer', 'remove_photos')
            @form.context[:remove_documents] = params.dig('offer', 'remove_documents')

            Decidim::Volunteering::Offers::Admin::RevertOfferToDraft.call(@form, offer, @questionnaire_form, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("decidim.volunteering.offers.admin.draft.reverted_to_draft")
                redirect_to offers_path
              end

              on(:invalid) do |reason|
                case reason
                when :not_verifying
                  flash[:alert] = I18n.t("decidim.volunteering.offers.admin.draft.not_verifying")
                when :not_authorized
                  flash[:alert] = I18n.t("decidim.volunteering.offers.admin.draft.not_authorized")
                else
                  flash.now[:alert] = I18n.t("form_invalid", scope: "volunteering_plat.notices.crud")
                end
                render action: "edit"
              end
            end
          end

          def clone
            @form = offer_form.from_model(offer)

            # Clear parent_offer to ensure cloned offer is independent
            # This prevents offer_was_published? from checking parent's status
            @form.parent_offer = nil

            # Set flag to indicate we're cloning, not editing
            # This will be checked in the view to enable questionnaire editing
            @cloning_offer = true

            # For cloning, create a new questionnaire form with copied data from original
            # Don't use initialize_questionnaire_form(offer) as it would reference the original questionnaire
            # which could be locked if the original offer was published
            @questionnaire_form = if offer.questionnaire.present?
                                    # Create form from params to get a detached copy of questionnaire data
                                    questionnaire_params = questionnaire_to_params(offer.questionnaire)
                                    form(Decidim::Forms::Admin::QuestionnaireForm).from_params(questionnaire_params)
                                  else
                                    form(Decidim::Forms::Admin::QuestionnaireForm).instance
                                  end

            render action: "edit"
          end

          def clone_offer
            if params[:offer].present?
              # POST request with form data - create form with params but ensure offer context
              @form = offer_form.from_params(params)
              @form.context[:current_offer] = offer # Pass original offer context for attachments
            else
              # GET request - show clone form with original offer data  
              @form = offer_form.from_model(offer)
            end

            # Clear parent_offer to ensure cloned offer is independent
            # This prevents offer_was_published? from checking parent's status
            @form.parent_offer = nil

            # For cloning questionnaire:
            # - On GET: load from original offer's questionnaire
            # - On POST: use params (same as update action) - from_params handles merging automatically
            @questionnaire_form = if params[:offer].present?
                                    # POST: User submitted - use params (like in update action)
                                    form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)
                                  elsif offer.questionnaire.present?
                                    # GET: Load from original
                                    questionnaire_params = questionnaire_to_params(offer.questionnaire)
                                    form(Decidim::Forms::Admin::QuestionnaireForm).from_params(questionnaire_params)
                                  else
                                    # No questionnaire
                                    form(Decidim::Forms::Admin::QuestionnaireForm).instance
                                  end

            # Fix validation errors during cloning by ensuring required fields are set
            @form.positions_enabled = offer.positions_enabled || false if @form.positions_enabled.nil?
            # Set recipients_type based on original offer's recipients
            @form.recipients_type = offer.recipients.member?("individuals") ? "individuals" : "groups" if @form.recipients_type.blank?
            # Set modules_radio based on original offer's modules
            @form.modules_radio = offer.modules_enabled? ? "yes_key" : "no_key" if @form.modules_radio.blank?

            # Set modules_radio based on original offer's modules
            @form.modules_radio = offer.modules_enabled? ? "yes_key" : "no_key" if @form.modules_radio.blank?
            # Ensure modules are set correctly
            @form.modules = offer.modules if structure_frozen?

            # Ensure institution_id is set from original offer
            @form.decidim_volunteering_institution_id = offer.decidim_volunteering_institution_id if @form.decidim_volunteering_institution_id.blank?

            @form.volunteer_age = 0 if @form.volunteer_age.blank?

            Decidim::Volunteering::Offers::Admin::CloneOffer.call(@form, @questionnaire_form) do
              on(:ok) do
                flash[:notice] = I18n.t("save.success", scope: "volunteering_plat.notices.crud")
                redirect_to offers_path
              end

              on(:invalid) do |reason|
                if reason == :institution_not_verified
                  flash.now[:alert] = I18n.t("offers.clone.institution_not_verified", scope: "decidim.admin")
                else
                  flash.now[:alert] = I18n.t("form_invalid", scope: "volunteering_plat.notices.crud")
                end
                render action: "edit"
              end
            end
          end

          def edit_published
            @form = offer_form.from_model(offer)
            @questionnaire_form = initialize_questionnaire_form(offer)

            render action: "edit"
          end

          def update_published
            @form = offer_form.from_params(params)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)

            Decidim::Volunteering::Offers::Admin::UpdatePublishedOffer.call(@form, @questionnaire_form) do
              on(:ok) do
                flash[:notice] = I18n.t("update.success", scope: "decidim.admin.offers")
                redirect_to offers_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("form_invalid", scope: "volunteering_plat.notices.crud")
                render action: "edit"
              end
            end
          end

          def request_changes
            modify_form = form(Decidim::Volunteering::Offers::Admin::ModifyOfferModalForm).from_params(
              reject_reason: params[:reject_reason],
              admin_note: params[:admin_note]
            )

            Decidim::Volunteering::Offers::Admin::RejectOffer.call(modify_form, offer, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("save.success", scope: "volunteering_plat.notices.crud")
                redirect_to offers_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("form_invalid", scope: "volunteering_plat.notices.crud")
                redirect_to offers_path
              end
            end
          end

          def edit_expired
            @form = offer_form.from_model(offer)
            @form.visibility_start_date = nil
            @form.visibility_end_date = nil
            @questionnaire_form = initialize_questionnaire_form(offer)

            render action: "edit"
          end

          def publish_expired
            @form = offer_form.from_params(params)
            @questionnaire_form = form(Decidim::Forms::Admin::QuestionnaireForm).from_params(params)

            Decidim::Volunteering::Offers::Admin::PublishExpiredOffer.call(@form, @questionnaire_form) do
              on(:ok) do
                flash[:notice] = I18n.t("save.success", scope: "volunteering_plat.notices.crud")
                redirect_to offers_path
              end

              on(:invalid) do
                flash[:notice] = I18n.t("save.success", scope: "volunteering_plat.notices.crud")
                render action: "edit"
              end
            end
          end

          private

          def response_options_url(params)
            nil
          end

          def default_params
            {
              attachment: form(AttachmentForm).from_params({}),
              registration_method: nil,
              engagement_time: nil,
              volunteer_age: nil
            }
          end

          def check_manage_permissions
            enforce_permission_to(:manage, :volunteering_offers)
          end

          def main_offer
            offer.parent_offer || offer
          end

          def offer_form
            form(Decidim::Volunteering::Offers::Admin::OfferForm)
          end

          def offers
            @offers ||= Decidim::Volunteering::Offers::Admin::CurrentUserOffers.for(current_organization, current_user)
          end

          def offer
            return nil unless params[:id]

            @offer ||= offers.find(params[:id])
          end

          def current_offer_for_editing
            @current_offer_for_editing ||= begin
                                             main_offer = offer
                                             return nil unless main_offer

                                             if main_offer.status_changes_required? ||
                                                main_offer.status_published_changes_required? ||
                                                main_offer.status_verifying? ||
                                                main_offer.status_published_verifying?
                                               # Find existing revision or it will be created in UpdateOffer command
                                               revision_offer = find_revision_offer(main_offer)
                                               revision_offer || main_offer
                                             else
                                               main_offer
                                             end
                                           end
          end

          def find_revision_offer(main_offer)
            main_offer.drafts.find_by(status: 'revision')
          end

          def base_query
            active_offers
          end

          def blank_task
            @blank_task ||= Decidim::Volunteering::Offers::Admin::TaskForm.new
          end

          def blank_position
            @blank_position ||= Decidim::Volunteering::Offers::Admin::PositionForm.new
          end

          def blank_additional_requirement
            @blank_additional_requirement ||= Decidim::Volunteering::Offers::Admin::AdditionalRequirementForm.new
          end

          def blank_extra_benefit
            @blank_extra_benefit ||= Decidim::Volunteering::Offers::Admin::BenefitForm.new
          end

          def categories
            @categories ||= Decidim::Volunteering::Offers::Category.all
          end

          def organizers
            @organizers ||= Decidim::Volunteering::Institutions::InstitutionOrganizationActive.new(current_organization).query
                                                                                              .select(:id, :name)
                                                                                              .order(name: :asc)
          end

          def organizer_select_options
            organizers.collect { |organizer| [organizer.name, organizer.id] }
          end

          def questionnaire
            # For new, create, clone and clone_offer actions, return a new questionnaire without answers
            # so that questions_editable? returns true in the view
            if action_name == 'new' || action_name == 'create' || action_name == 'clone' || action_name == 'clone_offer'
              @questionnaire ||= Decidim::Forms::Questionnaire.new
            else
              @questionnaire ||= current_offer_for_editing&.questionnaire || Decidim::Forms::Questionnaire.new
            end
          end

          def initialize_questionnaire_form(model = nil)
            return form(Decidim::Forms::Admin::QuestionnaireForm).from_model(model.questionnaire) if model&.questionnaire

            form(Decidim::Forms::Admin::QuestionnaireForm).instance
          end

          # Convert questionnaire to params hash for form initialization
          # Used when cloning offers to create a detached copy of questionnaire data
          # IMPORTANT: Does NOT include IDs - position-based matching relies on positions only
          # Including IDs causes duplication when questions are deleted/reordered
          def questionnaire_to_params(questionnaire)
            return {} unless questionnaire

            {
              questionnaire: {
                title: questionnaire.title,
                description: questionnaire.description,
                tos: questionnaire.tos,
                questions: questionnaire.questions.map do |question|
                  question_params = {
                    body: question.body,
                    description: question.description,
                    position: question.position,
                    mandatory: question.mandatory,
                    question_type: question.question_type,
                    max_choices: question.max_choices,
                    max_characters: question.max_characters
                  }

                  # Add answer options if present
                  if question.response_options.any?
                    question_params[:response_options] = question.response_options.map do |option|
                      {
                        body: option.body,
                        free_text: option.free_text
                      }
                    end
                  end

                  # Add matrix rows if present
                  if question.matrix_rows.any?
                    question_params[:matrix_rows] = question.matrix_rows.map do |row|
                      {
                        body: row.body,
                        position: row.position
                      }
                    end
                  end

                  # Add display conditions if present
                  if question.display_conditions.any?
                    question_params[:display_conditions] = question.display_conditions.map do |condition|
                      {
                        decidim_question_id: condition.decidim_question_id,
                        decidim_response_option_id: condition.decidim_response_option_id,
                        decidim_condition_question_id: condition.decidim_condition_question_id,
                        condition_type: condition.condition_type,
                        mandatory: condition.mandatory
                      }
                    end
                  end

                  # Add question_extended if present
                  if question.question_extended.present?
                    question_params[:question_extended] = {
                      min_characters: question.question_extended.min_characters
                    }
                  end

                  question_params
                end
              }
            }
          end

          def filter_params
            params.fetch(:filter, {}).permit(:application_status, :offer_position, offer_tags: [])
          end

          def collection
            @collection ||= Decidim::Volunteering::Offers::Admin::OffersQuery.new(current_organization, filter_params).query
          end

          # Override filtered_collection to support grouped statuses and revision title search
          def filtered_collection
            paginate(filtered_offers_scope)
          end

          # Filtered offers for the active list, without pagination, so the export
          # returns every row that matches the current search and filters.
          def filtered_offers_scope
            # Get ransack params - but exclude status_eq, title_or_description_cont, and registration_method_eq to handle them manually
            params_for_ransack = ransack_params.except(:status_eq, :title_or_description_cont, :registration_method_eq)
            ransack_query = base_query.ransack(params_for_ransack, auth_object: :admin)
            result = ransack_query.result

            # If filtering by status, map grouped statuses
            if ransack_params[:status_eq].present?
              status = ransack_params[:status_eq]
              statuses_to_search = case status
                                   when 'verifying'
                                     # Search for both verifying and published_verifying
                                     ['verifying', 'published_verifying']
                                   when 'changes_required'
                                     # Search for both changes_required and published_changes_required
                                     ['changes_required', 'published_changes_required']
                                   else
                                     # For other statuses, search only for the selected status
                                     [status]
                                   end

              # Apply status filter
              result = result.where(status: statuses_to_search)
            end

            # Handle title/description search to include revision titles
            if ransack_params[:title_or_description_cont].present?
              search_term = ransack_params[:title_or_description_cont]
              result = result.where(
                "decidim_volunteering_offers.id IN (
                  SELECT DISTINCT main_offers.id
                  FROM decidim_volunteering_offers main_offers
                  LEFT JOIN decidim_volunteering_offers revision_offers 
                    ON revision_offers.decidim_volunteering_offer_parent_id = main_offers.id 
                    AND revision_offers.status = 'revision'
                  WHERE 
                    main_offers.title::text ILIKE :search 
                    OR main_offers.description::text ILIKE :search
                    OR revision_offers.title::text ILIKE :search
                    OR revision_offers.description::text ILIKE :search
                )",
                search: "%#{search_term}%"
              )
            end

            # Handle registration_method filter to include revision registration methods
            if ransack_params[:registration_method_eq].present?
              registration_method = ransack_params[:registration_method_eq]
              result = result.where(
                "decidim_volunteering_offers.id IN (
                  SELECT DISTINCT main_offers.id
                  FROM decidim_volunteering_offers main_offers
                  LEFT JOIN decidim_volunteering_offers revision_offers 
                    ON revision_offers.decidim_volunteering_offer_parent_id = main_offers.id 
                    AND revision_offers.status = 'revision'
                  WHERE 
                    main_offers.registration_method = :method
                    OR revision_offers.registration_method = :method
                )",
                method: registration_method
              )
            end

            result.preload(:institution, :categories, drafts: :categories).order(created_at: :desc)
          end

          def request_changes_form
            @request_changes_form ||= form(Decidim::Volunteering::Offers::Admin::ModifyOfferModalForm).instance
          end

          def editing_offer?
            %w(edit update).member?(params[:action])
          end

          # Override status_options to show only active offer statuses
          def status_options
            # Map statuses, merging published_verifying with verifying and published_changes_required with changes_required
            # Exclude archived, deleted, revision, and draft (draft only for admins)
            excluded_statuses = ['archived', 'deleted', 'revision']

            statuses = Decidim::Volunteering::Offer.statuses.except(*excluded_statuses)

            # Create a hash to group merged statuses
            grouped_statuses = {}

            statuses.each do |key, value|
              case key
              when 'published_verifying'
                # Skip - will be merged with verifying
                next
              when 'published_changes_required'
                # Skip - will be merged with changes_required
                next
              when 'verifying'
                # Use verifying as the key for both verifying and published_verifying
                grouped_statuses[key] = [value, statuses['published_verifying']].compact
              when 'changes_required'
                # Use changes_required as the key for both changes_required and published_changes_required
                grouped_statuses[key] = [value, statuses['published_changes_required']].compact
              else
                grouped_statuses[key] = [value]
              end
            end

            # Map to display format
            grouped_statuses.map { |key, _values| [I18n.t("decidim.volunteering.offers.offer_status.#{key}"), key] }
                            .sort_by { |status| ActiveSupport::Inflector.transliterate(status.first).downcase }
          end

          # Show status filter for active offers (multiple statuses available)
          def show_status_filter?
            true
          end

          # No default status value for active offers (show "All" by default)
          def default_status_value
            nil
          end

          def check_offer_editable
            return unless params[:id]

            # Find offer directly without scope restrictions to check if it's archived/deleted
            current_offer = Decidim::Volunteering::Offer.find_by(id: params[:id], organization: current_organization)
            return unless current_offer

            if current_offer.status_archived?
              flash[:alert] = I18n.t("decidim.admin.volunteering.offers.actions.edit.error.offer_archived")
              redirect_to offers_path
            elsif current_offer.status_deleted?
              flash[:alert] = I18n.t("decidim.admin.volunteering.offers.actions.edit.error.offer_deleted")
              redirect_to offers_path
            end
          end

          def check_institution_status
            return if current_user&.admin?

            institution = current_user&.organizer? ? current_user.institution : nil
            return redirect_to_index_with_error unless institution

            # Block only NEW status - organizer must wait for admin action
            if institution.status == Institutions::Enums::InstitutionStatus::NEW
              redirect_to_index_with_error
            end
          end

          def redirect_to_index_with_error
            flash[:alert] = I18n.t("offers.create.institution_not_verified", scope: "decidim.admin")
            redirect_to offers_path
          end
        end
      end
    end
  end
end
