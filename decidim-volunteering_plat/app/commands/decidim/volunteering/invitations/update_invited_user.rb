module Decidim
  module Volunteering
    module Invitations
      class UpdateInvitedUser < Decidim::Command
        def initialize(form, user)
          @form = form
          @user = user
          @invitation_token = form.invitation_token
        end

        def call
          return broadcast(:invalid, @user, @invitation_token) unless form.valid?

          transaction do
            if @user.roles.include?(Decidim::VolunteeringPlat.role("volunteer"))
              create_volunteer_additional_data
              handle_guardian_consent if needs_guardian_consent?
            else
              create_user_additional_data
            end
            subscribe_to_bulletin_list
          end
          broadcast(:ok, @user)
        rescue ActiveRecord::RecordInvalid
          broadcast(:invalid, @user, @invitation_token)
        end

        def create_user_additional_data
          partner_org = find_or_create_partner_organization if @user.partner?

          base_attributes = {
            first_name: form.first_name,
            last_name: form.last_name,
            user: @user,
            organization: form.current_organization,
            is_adult: true
          }

          base_attributes[:decidim_volunteering_partner_organization_id] = partner_org.id if partner_org

          @user_additional = Decidim::Volunteering::Accounts::UserAdditionalData.create!(
            base_attributes
          )
        end

        def create_volunteer_additional_data
          base_attributes = {
            first_name: form.first_name,
            last_name: form.last_name,
            user: @user,
            organization: form.current_organization,
          }
          @user_additional = Decidim::Volunteering::Accounts::UserAdditionalData.create!(
            base_attributes.merge(additional_attributes)
          )
        end

        private

        attr_reader :form

        def additional_attributes
          attributes = {
            is_adult: @user.volunteer? ? form&.is_adult : true
          }

          if needs_guardian_consent?
            attributes.merge!({
                                guardian_consent_email: form.guardian_consent_email,
                                guardian_consent_confirmation_token: generate_guardian_token,
                                guardian_consent_confirmation_sent: Time.current
                              })
          end

          attributes
        end

        def needs_guardian_consent?
          form.is_adult == false && form.guardian_consent_email.present? && @user.volunteer?
        end

        def generate_guardian_token
          SecureRandom.urlsafe_base64(32)
        end

        def handle_guardian_consent
          send_guardian_consent_email
        end

        def send_guardian_consent_email
          Decidim::Volunteering::Registration::VolunteerRegistrationGuardianMailer.confirmation_email(
            guardian_email: @user_additional.guardian_consent_email,
            user: @user,
            token: @user_additional.guardian_consent_confirmation_token,
            organization: form.current_organization,
            first_name: form.first_name,
            last_name: form.last_name
          ).deliver_now
        end

        def find_or_create_partner_organization
          return nil unless form.partner_organization_name.present?

          organization_name = form.partner_organization_name.strip

          Decidim::Volunteering::PartnerOrganization.find_or_create_by!(
            name: organization_name,
            decidim_organization_id: form.current_organization.id
          )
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
            Rails.logger.info "User #{@user.id} subscribed to bulletin list '#{list_name}' during invitation acceptance"
          else
            Rails.logger.warn "Bulletin list '#{list_name}' not found for organization #{form.current_organization.id}"
          end
        rescue => e
          Rails.logger.error "Failed to subscribe user to bulletin list during invitation: #{e.message}"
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