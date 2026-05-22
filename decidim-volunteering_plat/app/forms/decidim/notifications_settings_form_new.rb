# frozen_string_literal: true

module Decidim
  # The form object that handles the data behind updating a user's
  # notifications settings in their profile page with volunteering platform extensions.
  class NotificationsSettingsFormNew < Form
    mimic :user

    # Volunteering platform specific notification attributes
    # For volunteers (vplat_volunteer)
    attribute :email_oferta_zgloszenie_o, Boolean, default: true
    attribute :email_oferta_wydarzenie_nadchodzace_w, Boolean, default: true
    attribute :email_oferta_subscrypcja_w, Boolean, default: true
    attribute :email_wiadomosc_w_o_p, Boolean, default: true
    attribute :email_wiadomosc_podsumowanie_w_o_p, Boolean, default: false

    # For organizers (vplat_organizer)
    attribute :email_oferta_zgloszenie_o_org, Boolean, default: true
    attribute :email_oferta_ankieta_o, Boolean, default: true
    attribute :email_wydarzenie_nadchodzace_w_o_org, Boolean, default: true
    attribute :email_wiadomosc_w_o_p_org, Boolean, default: true
    attribute :email_wiadomosc_podsumowanie_w_o_p_org, Boolean, default: false

    # For partners (vplat_partner)
    attribute :email_wydarzenie_zgloszenie_p, Boolean, default: true
    attribute :email_wiadomosc_w_o_p_partner, Boolean, default: true
    attribute :email_wiadomosc_podsumowanie_w_o_p_partner, Boolean, default: false

    # For admins
    attribute :email_oferta_nowa_a, Boolean, default: true
    attribute :email_rejestracja_nowa_o, Boolean, default: true
    attribute :email_podsumowanie_zmian_a, Boolean, default: false

    def map_model(user)
      # Map volunteering notification settings from user's notification_settings
      settings = user.notification_settings || {}

      # Volunteer settings
      self.email_oferta_zgloszenie_o = settings.fetch("email_oferta_zgloszenie_o", true)
      self.email_oferta_wydarzenie_nadchodzace_w = settings.fetch("email_oferta_wydarzenie_nadchodzace_w", true)
      self.email_oferta_subscrypcja_w = settings.fetch("email_oferta_subscrypcja_w", true)
      self.email_wiadomosc_w_o_p = settings.fetch("email_wiadomosc_w_o_p", true)
      self.email_wiadomosc_podsumowanie_w_o_p = settings.fetch("email_wiadomosc_podsumowanie_w_o_p", false)

      # Organizer settings
      self.email_oferta_zgloszenie_o_org = settings.fetch("email_oferta_zgloszenie_o_org", true)
      self.email_oferta_ankieta_o = settings.fetch("email_oferta_ankieta_o", true)
      self.email_wydarzenie_nadchodzace_w_o_org = settings.fetch("email_wydarzenie_nadchodzace_w_o_org", true)
      self.email_wiadomosc_w_o_p_org = settings.fetch("email_wiadomosc_w_o_p_org", true)
      self.email_wiadomosc_podsumowanie_w_o_p_org = settings.fetch("email_wiadomosc_podsumowanie_w_o_p_org", false)

      # Partner settings
      self.email_wydarzenie_zgloszenie_p = settings.fetch("email_wydarzenie_zgloszenie_p", true)
      self.email_wiadomosc_w_o_p_partner = settings.fetch("email_wiadomosc_w_o_p_partner", true)
      self.email_wiadomosc_podsumowanie_w_o_p_partner = settings.fetch("email_wiadomosc_podsumowanie_w_o_p_partner", false)

      # Admin settings
      self.email_oferta_nowa_a = settings.fetch("email_oferta_nowa_a", true)
      self.email_rejestracja_nowa_o = settings.fetch("email_rejestracja_nowa_o", true)
      self.email_podsumowanie_zmian_a = settings.fetch("email_podsumowanie_zmian_a", false)
    end

    # Helper methods to get volunteering notification settings as hash
    def volunteering_notification_settings
      settings = {}

      if current_user&.volunteer?
        settings.merge!(
          "email_oferta_zgloszenie_o" => email_oferta_zgloszenie_o,
          "email_oferta_wydarzenie_nadchodzace_w" => email_oferta_wydarzenie_nadchodzace_w,
          "email_oferta_subscrypcja_w" => email_oferta_subscrypcja_w,
          "email_wiadomosc_w_o_p" => email_wiadomosc_w_o_p,
          "email_wiadomosc_podsumowanie_w_o_p" => email_wiadomosc_podsumowanie_w_o_p
        )
      end

      if current_user&.organizer?
        settings.merge!(
          "email_oferta_zgloszenie_o_org" => email_oferta_zgloszenie_o_org,
          "email_oferta_ankieta_o" => email_oferta_ankieta_o,
          "email_wydarzenie_nadchodzace_w_o_org" => email_wydarzenie_nadchodzace_w_o_org,
          "email_wiadomosc_w_o_p_org" => email_wiadomosc_w_o_p_org,
          "email_wiadomosc_podsumowanie_w_o_p_org" => email_wiadomosc_podsumowanie_w_o_p_org
        )
      end

      if current_user&.partner?
        settings.merge!(
          "email_wydarzenie_zgloszenie_p" => email_wydarzenie_zgloszenie_p,
          "email_wiadomosc_w_o_p_partner" => email_wiadomosc_w_o_p_partner,
          "email_wiadomosc_podsumowanie_w_o_p_partner" => email_wiadomosc_podsumowanie_w_o_p_partner
        )
      end

      if current_user&.admin?
        settings.merge!(
          "email_oferta_nowa_a" => email_oferta_nowa_a,
          "email_rejestracja_nowa_o" => email_rejestracja_nowa_o,
          "email_podsumowanie_zmian_a" => email_podsumowanie_zmian_a
        )
      end

      settings
    end

    # Get all notification settings including volunteering ones
    def all_notification_settings
      (notification_settings || {}).merge(volunteering_notification_settings)
    end
  end
end
