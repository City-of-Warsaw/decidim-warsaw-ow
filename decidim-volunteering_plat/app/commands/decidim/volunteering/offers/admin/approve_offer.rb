# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class ApproveOffer < Decidim::Command
          include ActsAsOfferCrud

          attr_reader :form, :questionnaire_form, :user

          def initialize(form, questionnaire_form, offer, user)
            @form = form
            @questionnaire_form = questionnaire_form
            @offer = offer
            @user = user
          end

          def call
            return broadcast(:invalid, :already_approved) if @offer.status_active?

            # Store old values for subscription change detection before updating
            if @offer.parent_offer
              main_offer = @offer.parent_offer
              @old_category_ids = main_offer.category_ids
              @old_districts = main_offer.districts
            end

            Decidim.traceability.perform_action!(:approve, @offer, @user) do
              transaction do
                if @offer.parent_offer
                  update_active_from_draft
                end
                update_offer_status!
              end
            end

            notify_organizer
            notify_subscribers

            broadcast(:ok, @offer)
          end

          private

          def update_offer_status!
            # If the offer (main_offer after applying revision) has a visibility_end_date in the past
            # then mark it as expired instead of active. Otherwise set to active.
            target = updating_offer

            # Build a candidate visibility_end_date - prefer the updated offer (when a revision exists)
            candidate_end_date = if @offer.parent_offer
                                   # @offer is a revision; its attributes were already copied to main_offer in update_active_from_draft
                                   target.visibility_end_date
                                 else
                                   target.visibility_end_date
                                 end

            if candidate_end_date.present? && candidate_end_date <= Time.zone.now
              target.status = :expired
            else
              target.status = :active
              # Update last_activated_at timestamp when setting offer to active status
              target.last_activated_at = Time.zone.now
            end

            target.verifier = @user
            target.admin_note = @form.admin_note
            target.verified_at = Time.zone.now
            target.save!
          end

          def notify_organizer
            main_offer = @offer.parent_offer || @offer
            Decidim::Volunteering::Offers::Admin::VerificationOfferMailer.send_offer_approval_to_organizer(main_offer).deliver_later
          end

          def notify_subscribers
            main_offer = @offer.parent_offer || @offer

            # Determine which subscriptions should be notified based on changes
            subscriptions_to_notify = if @offer.parent_offer
                                        # This is an edited offer - only notify about new matches
                                        new_matching_subscriptions(main_offer)
                                      else
                                        # This is a new offer - notify all matching subscriptions
                                        subscriptions(main_offer)
                                      end

            # Queue notifications for daily batch delivery
            subscriptions_to_notify.each do |subscription|
              Decidim::Volunteering::Offers::PendingOfferNotification.find_or_create_by!(
                offer: main_offer,
                subscription: subscription
              )
            end
          end

          def subscriptions(offer)
            Decidim::Volunteering::Offers::OfferSubscribers.new(offer).query
          end

          def new_matching_subscriptions(main_offer)
            # Get current matching subscriptions (after update)
            current_subscriptions = subscriptions(main_offer)

            # Build query for old subscriptions based on values before update
            old_subscriptions = Decidim::Volunteering::Offers::OfferSubscription
                                  .left_outer_joins(:subscriber)
                                  .where.not(confirmed_at: nil)
                                  .joins(:categories)
                                  .where("districts && ARRAY[?]::varchar[] OR decidim_volunteering_offer_categories.id IN (?)",
                                         @old_districts, @old_category_ids)
                                  .where(offer_type: main_offer.group_offer? ? "groups" : "individuals")
                                  .distinct

            # Return only new subscriptions (not in old list)
            current_subscriptions.where.not(id: old_subscriptions.pluck(:id))
          end

          def update_active_from_draft
            main_offer = @offer.parent_offer

            # 1. Rewrite main offer attributes from revision offer
            offer_attributes = @offer.attributes.except(
              'id', 'created_at', 'updated_at', 'decidim_volunteering_offer_parent_id',
              'status', 'verifier_id', 'verified_at', 'legacy_id'
            )
            main_offer.update!(offer_attributes)

            # 2. Rewrite main offer categories from revision offer
            main_offer.categories = @offer.categories

            # 3. Update tasks from revision offer to main offer
            main_offer.tasks.destroy_all
            @offer.tasks.each do |task|
              main_offer.tasks.create!(task.attributes.except('id', 'decidim_volunteering_offer_id'))
            end

            # 4. Rewrite additional requirements (additional_requirements)
            main_offer.additional_requirements.destroy_all
            @offer.additional_requirements.each do |req|
              main_offer.additional_requirements.create!(req.attributes.except('id', 'decidim_volunteering_offer_id'))
            end

            # 5. Rewrite extra benefits (extra_benefits)
            main_offer.extra_benefits.destroy_all
            @offer.extra_benefits.each do |benefit|
              main_offer.extra_benefits.create!(benefit.attributes.except('id', 'decidim_volunteering_offer_id'))
            end

            # 6. Rewrite offer tags (offer_tags)
            main_offer.offer_tags.destroy_all
            @offer.offer_tags.each do |tag|
              main_offer.offer_tags.create!(tag.attributes.except('id', 'decidim_volunteering_offer_id'))
            end

            # 7. Rewrite attachments from revision offer to main offer
            main_offer.attachments.destroy_all
            @offer.attachments.each do |attachment|
              new_attachment = attachment.dup
              new_attachment.attached_to = main_offer
              new_attachment.save!

              # Attach the same file blob
              if attachment.file.attached?
                new_attachment.file.attach(attachment.file.blob)
              end
            end

            # 8. Rewrite questionnaire from revision offer to main offer
            # Check if main offer has any applications
            has_applications = main_offer.applications.exists?

            if @offer.questionnaire && main_offer.questionnaire
              if has_applications
                # Main offer has applications - only update questionnaire metadata, preserve questions
                main_offer.questionnaire.update!(
                  title: @offer.questionnaire.title,
                  description: @offer.questionnaire.description,
                  tos: @offer.questionnaire.tos,
                  published_at: @offer.questionnaire.published_at
                )
              else
                # No applications - safe to update questions
                # Update questionnaire metadata
                main_offer.questionnaire.update!(
                  title: @offer.questionnaire.title,
                  description: @offer.questionnaire.description,
                  tos: @offer.questionnaire.tos,
                  published_at: @offer.questionnaire.published_at
                )

                # Delete old questions and copy new ones from revision using service
                # First delete all question_extended records to avoid foreign key constraint
                main_offer.questionnaire.questions.each do |question|
                  Decidim::Forms::Extended::QuestionExtended.where(decidim_forms_question_id: question.id).destroy_all
                end
                # Now delete the questions themselves
                main_offer.questionnaire.questions.destroy_all

                # Use the cloner service to copy questions
                Decidim::Volunteering::QuestionnaireClonerService.new(
                  @offer.questionnaire,
                  main_offer.questionnaire,
                  skip_questionnaire_creation: true
                ).call
              end
            elsif @offer.questionnaire && !main_offer.questionnaire
              # No questionnaire exists in main offer yet - create new one using service
              new_questionnaire = Decidim::Volunteering::QuestionnaireClonerService.new(
                @offer.questionnaire,
                main_offer
              ).call

              # Assign questionnaire to main offer
              main_offer.update!(questionnaire: new_questionnaire)
            end

            # 9. Save changes to main offer
            main_offer.save!

            # 10. Manually cleanup question_extended records from all drafts before destroying them
            # This is necessary because destroy_all doesn't trigger dependent: :destroy callbacks
            draft_question_ids = []
            main_offer.drafts.each do |draft|
              if draft.questionnaire
                draft_question_ids.concat(draft.questionnaire.questions.pluck(:id))
              end
            end

            # Delete question_extended records directly via SQL to avoid FK constraint issues
            if draft_question_ids.any?
              ActiveRecord::Base.connection.execute(
                "DELETE FROM decidim_forms_questions_extended WHERE decidim_forms_question_id IN (#{draft_question_ids.join(',')})"
              )
            end

            # 11. Delete document templates associated with draft offers to avoid FK constraint violation
            draft_offer_ids = main_offer.drafts.pluck(:id)
            if draft_offer_ids.any?
              Decidim::Volunteering::DocumentGenerator::DocumentTemplate
                .where(decidim_volunteering_offer_id: draft_offer_ids)
                .destroy_all
            end

            # 12. Remove revision offer and other drafts
            main_offer.drafts.destroy_all
          end

          def updating_offer
            @offer.parent_offer || @offer
          end
        end
      end
    end
  end
end
