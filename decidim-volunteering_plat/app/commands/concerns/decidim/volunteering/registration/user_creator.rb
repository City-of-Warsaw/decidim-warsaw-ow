# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      module UserCreator
        extend ActiveSupport::Concern

        attr_reader :additional_attributes, :form

        included do
          def create_user
            # Generate unique nickname if not provided by form
            nickname = form.respond_to?(:nickname) && form.nickname.present? ? form.nickname : generate_unique_nickname

            @user = User.create!(
              email: form.email,
              name: form.name,
              nickname: nickname,
              password: form.password,
              password_updated_at: Time.current,
              organization: form.current_organization,
              tos_agreement: form.tos_agreement,
              newsletter_notifications_at: nil, # Newsletter subscription now handled by Bulletin module via rodo checkbox
              accepted_tos_version: form.current_organization.tos_version,
              locale: form.current_locale,
              roles: [form.account_type],
              # Set real-time notifications for all new users
              notifications_sending_frequency: "real_time",
              # Disable the ability to receive direct messages from other users
              direct_message_types: "none"
            )
          end

          def given_consents
            (consents || {}).transform_values { |value| value == true ? Time.zone.now.to_i : nil }
          end

          def create_user_additional_data
            attributes = {
              first_name: form.first_name,
              last_name: form.last_name,
              organization: form.current_organization,
              given_consents:,
              user: @user
            }

            if additional_attributes
              attributes = attributes.merge(additional_attributes)
            end

            @user_additional = Decidim::VolunteeringPlat::UserAdditionalData.create!(attributes)
          end

          def consents
            {}
          end

          def subscribe_to_bulletin_list
            # Check if user consented to newsletter
            # For adults: check form.rodo
            # For minors: check form.rodo_2_non_adult (guardian's consent for child's newsletter)
            should_subscribe = if form.respond_to?(:is_adult) && form.is_adult == false
                                 form.respond_to?(:rodo_2_non_adult) && form.rodo_2_non_adult
                               else
                                 form.respond_to?(:rodo) && form.rodo
                               end

            return unless should_subscribe

            list_name = bulletin_list_name_for_role(@user.roles.first)
            return if list_name.nil?

            list = Decidim::Bulletin::List.find_by(
              name: list_name,
              organization: form.current_organization
            )

            if list
              Decidim::Bulletin::BulletinListSubscriptionService.new.subscribe_user_to_list(@user, list)
              Rails.logger.info "User #{@user.id} subscribed to bulletin list '#{list_name}'"
            else
              Rails.logger.warn "Bulletin list '#{list_name}' not found for organization #{form.current_organization.id}"
            end
          rescue => e
            Rails.logger.error "Failed to subscribe user to bulletin list: #{e.message}"
          end

          private

          def generate_unique_nickname
            # Generate nickname from name or email
            base_name = if form.respond_to?(:first_name) && form.respond_to?(:last_name) && form.first_name.present? && form.last_name.present?
                          "#{form.first_name} #{form.last_name}"
                        elsif form.respond_to?(:name) && form.name.present?
                          form.name
                        else
                          form.email.split('@').first
                        end

            # Clean and prepare base nickname
            base_nickname = base_name.parameterize.underscore[0, 20]
            nickname = base_nickname
            suffix = 1

            # Ensure uniqueness by adding suffix if needed
            while User.exists?(nickname: nickname, decidim_organization_id: form.current_organization.id, deleted_at: nil)
              suffix += 1
              max_base_length = 20 - suffix.to_s.length - 1 # -1 for underscore
              nickname = "#{base_nickname[0, max_base_length]}_#{suffix}"
            end

            Rails.logger.info "Generated unique nickname: #{nickname} (base: #{base_nickname})" if nickname != base_nickname
            
            nickname
          end

          def bulletin_list_name_for_role(role)
            case role
            when "vplat_volunteer"
              "Lista Wolontariuszy"
            when "vplat_organizer"
              "Lista Koordynatorów Organizacji"
            when "vplat_partner"
              "Lista Partnerów"
            else
              nil
            end
          end
        end
      end
    end
  end
end
