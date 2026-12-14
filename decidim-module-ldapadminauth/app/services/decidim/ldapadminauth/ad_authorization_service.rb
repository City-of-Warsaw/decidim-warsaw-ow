# frozen_string_literal: true

module Decidim
  module Ldapadminauth
    class AdAuthorizationService

      # Public: Initializes the command.
      #
      # login    - user login
      # password - user AD password
      def initialize(login, password)
        @login = login
        @password = password
        @required_group = ENV["AD_REQUIRED_GROUP"]

        @ad_service = Decidim::Ldapadminauth::AdService.new
      end

      def call
        return false if @login.blank? || @password.blank?

        @ad_user = @ad_service.get_ad_user(@login)
        return unless ad_user

        # validate password with AD
        return unless ad_user_authenticated?
        # check if user has valid role in system
        return unless ad_user_authorized?
        # Upsert user in local database
        Decidim::User.transaction do
          find_or_create_user(ad_user)
          update_user(ad_user)
        end

        @user
      end

      attr_accessor :ad_user
      attr_reader :user

      def ad_user_authenticated?
        @ad_service.bind_as(ad_user.ad_dn, @password)
      end

      def ad_user_authorized?
        if @required_group == "" || ad_user.groups.include?(@required_group)
          true
        else
          false
        end
      end

      def find_or_create_user(ad_user)
        @user = find_user(ad_user) || create_user(ad_user)
      end

      # Create new user form AD data
      def create_user(ad_user)
        puts "Organization: #{Current.organization}"
        password = gen_password
        nickname = ad_user.ad_name.to_s.downcase
        user = Decidim::User.new(
          email: ad_user.email,
          name: ad_user.ad_name,
          nickname: nickname,
          password: password,
          password_confirmation: password,
          organization: Current.organization,
          tos_agreement: true,
          locale: 'pl',
          skip_invitation: true,
          confirmed_at: DateTime.current,
          password_updated_at: Time.current,
          extended_data: { "password_expired" => false },
          notifications_sending_frequency: "real_time",
          direct_message_types: "none"
        )
        user.save(validate: false)

        base_attributes = {
          first_name: ad_user.first_name,
          last_name: ad_user.last_name,
          user:,
          organization: Current.organization,
        }
        user_additional = Decidim::Volunteering::Accounts::UserAdditionalData.new(
          base_attributes,
        )
        user_additional.save(validate: false)
        user
      end

      # Find user by nickname or e-mail
      def find_user(ad_user)
        user = Decidim::User.find_by(nickname: ad_user.ad_name.to_s.downcase)
        if not user.present?
          user = Decidim::User.find_by(email: ad_user.email)
        end
        user
      end

      # Update user's data from AD
      def update_user(ad_user)
        return unless @user
        puts "User: #{@user}"
        @user.update_columns(
          email: ad_user.email,
          admin: true,
          nickname: ad_user.ad_name.to_s.downcase,
          name: ad_user.ad_name,
          # fix for all the invitations that were sent by mistake
          confirmed_at: DateTime.current,
          confirmation_sent_at: nil,
          confirmation_token: nil
        )
        additional_attributes = Decidim::Volunteering::Accounts::UserAdditionalData.find_by(decidim_user_id: @user.id)
        if not additional_attributes.present?
          additional_attributes = Decidim::Volunteering::Accounts::UserAdditionalData.new()
          additional_attributes.organization = Current.organization
          additional_attributes.user = @user
        end
        additional_attributes.first_name = ad_user.first_name
        additional_attributes.last_name = ad_user.last_name
        additional_attributes.save(validate: false)
      end

      def authenticate(login, password)
        if login && password
          ldap = AdService.new

          attrs = ldap.authenticate(login, password)
          initialize_ldap_con(attrs.dn, password).bind
        end
      end

      # Generate random password
      def gen_password
        "#{::Faker::Lorem.word}#{::Faker::Number.between(from: 0, to: 9)}#{::Faker::Lorem.word}#{::Faker::Number.between(from: 0, to: 9)}"
      end

    end
  end
end