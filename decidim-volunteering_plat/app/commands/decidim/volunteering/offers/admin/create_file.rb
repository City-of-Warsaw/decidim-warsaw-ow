module Decidim
  module Volunteering
    module Offers
      module Admin
        class CreateFile < Decidim::Commands::CreateResource
          attr_reader :form, :offer

          def initialize(form, offer, current_user)
            @form = form
            @offer = offer
            @current_user = current_user
          end

          def call
            return broadcast(:invalid) if @form.invalid?

            @file = create_file!
            send_new_file_notification(@file)

            broadcast(:ok, @offer)
          end

          private

          attr_reader :current_user

          def create_file!
            @file = Decidim.traceability.create!(
              Decidim::Volunteering::Offers::OfferFile,
              current_user,
              attributes,
              extra_log_attributes
            )
          end

          def send_new_file_notification(file)
            affected_users = determine_affected_users(file)
            return if affected_users.empty?

            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.new_offer_file",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::NewOfferFileEvent,
              resource: @offer,
              affected_users: affected_users,
              extra: {
                file_name: file.name,
                offer_title: @offer.title,
                file_id: file.id
              }
            )
          end

          def determine_affected_users(file)
            # Get all accepted applications for the offer
            accepted_applications = Decidim::Volunteering::Offers::OfferApplication
              .where(decidim_volunteering_offer_id: @offer.id, status: 'accepted')
              .includes(:user)

            return [] if accepted_applications.empty?

            case file.share['share']
            when 'all'
              # All accepted volunteers
              accepted_applications.map(&:user).uniq
            when 'task_team_share'
              # Volunteers in specific task teams
              task_team_ids = file.share['task_team_ids'].reject(&:blank?).map(&:to_i)
              return [] if task_team_ids.empty?

              Decidim::Volunteering::Offers::OfferTaskTeamMember
                .where(decidim_volunteering_offer_task_team_id: task_team_ids)
                .includes(:user)
                .map(&:user)
                .uniq
            when 'position_share'
              # Volunteers assigned to specific positions
              position_ids = file.share['position_ids'].reject(&:blank?).map(&:to_i)
              return [] if position_ids.empty?

              Decidim::Volunteering::Offers::OfferApplicationPosition
                .joins(:offer_application)
                .where(decidim_volunteering_offer_position_id: position_ids)
                .where(offer_applications: { decidim_volunteering_offer_id: @offer.id, status: 'accepted' })
                .includes(offer_application: :user)
                .map { |position| position.offer_application.user }
                .uniq
            else
              # 'none' or unknown - no notifications
              []
            end
          end

          def attributes
            @share_data = {
              share: @form.share,
              task_team_ids: @form.task_team_ids.compact_blank,
              position_ids: @form.position_ids.compact_blank
            }
            {
              name: @form.name,
              decidim_volunteering_catalog_id: @form.decidim_volunteering_catalog_id,
              decidim_volunteering_offer_id: @offer.id,
              decidim_user_id: current_user.id,
              decidim_organization_id: @offer.organization.id,
              share: @share_data
            }.merge(
              attachment_attributes(:offer_file)
            )
          end

          def extra_log_attributes
            {
              offer: {
                id: @offer.id,
                title: @offer.title
              }
            }
          end
        end
      end
    end
  end
end
