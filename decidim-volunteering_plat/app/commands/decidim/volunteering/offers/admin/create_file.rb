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
            OfferRepositoryAccessQuery.recipients_for(
              offer: @offer,
              share_config: file.inherited_share
            )
          end

          def attributes
            {
              name: @form.name,
              decidim_volunteering_catalog_id: @form.decidim_volunteering_catalog_id,
              decidim_volunteering_offer_id: @offer.id,
              decidim_user_id: current_user.id,
              decidim_organization_id: @offer.organization.id,
              share: @form.share_data_attributes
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
