# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module MessagesHelper
          # Helper method to generate a link for sending a message to specific recipients
          def new_message_with_recipients_path(offer, recipient_ids, options = {})
            recipient_ids_param = Array(recipient_ids).join(',')
            new_offer_message_path(offer, options.merge(recipient_ids: recipient_ids_param))
          end

          # Helper method to format recipient display name with context
          def recipient_display_name(user, context = nil)
            name = user.name
            name += " (#{context})" if context.present?
            name
          end

          # Helper method to get full name of user from additional data
          def user_full_name(user)
            return "Nieznany użytkownik" unless user

            if user.additional_data&.first_name.present? && user.additional_data&.last_name.present?
              "#{user.additional_data.first_name} #{user.additional_data.last_name}".strip
            else
              user.name || "Nieznany użytkownik"
            end
          end

          # Helper method to check if current user can send messages in this offer context
          def can_send_messages_in_offer?(offer)
            current_user&.admin? ||
              current_user&.organizer? ||
              offer.participatory_space.can_be_managed_by?(current_user)
          end

        end
      end
    end
  end
end
