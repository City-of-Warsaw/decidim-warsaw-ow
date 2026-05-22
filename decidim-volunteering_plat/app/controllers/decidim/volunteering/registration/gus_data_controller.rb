# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class GusDataController < RegistrationController
        # Invisible captcha for honeypot spam protection
        # Note: timestamp check is disabled because this is an AJAX endpoint
        # without page load - timestamp would always fail
        invisible_captcha only: :fetch,
                          on_spam: :spam_detected,
                          timestamp_enabled: false

        def fetch
          regon = params[:regon]

          if regon.blank?
            render json: { error: I18n.t("decidim.volunteering.registration.organizations.labels.gus.regon_required") }, status: :bad_request
            return
          end

          result = GusDataService.fetch_by_regon(regon)

          if result.success?
            render json: {
              success: true,
              data: result.data
            }
          else
            # Handle specific error messages
            if result.error.include?("JDG (Jednostka Działalności Gospodarczej)")
              render json: {
                error: result.error # Use the detailed error message directly
              }, status: :unprocessable_entity
            elsif result.error.include?("Brakuje wymaganych danych organizacyjnych")
              render json: {
                error: result.error # Use the detailed error message directly
              }, status: :unprocessable_entity
            else
              # Legacy error handling for existing cases
              error_key = case result.error
                          when "REGON number is required"
                            "regon_required"
                          when "No data found for given REGON"
                            "no_data_found"
                          else
                            "api_error"
                          end

              render json: {
                error: I18n.t("decidim.volunteering.registration.organizations.labels.gus.#{error_key}")
              }, status: error_status_for(result.error)
            end
          end
        end

        private

        def spam_detected
          # Detect spam type for better logging (only honeypot for this endpoint)
          # Note: This endpoint uses honeypot detection only, not timestamp
          # Timestamp-based rate limiting would fail for AJAX calls
          spam_type = if params[:email].present? || params[:subtitle].present? || params[:website].present?
                        "honeypot"
                      else
                        "unknown"
                      end

          Rails.logger.warn "Spam detected (#{spam_type}) in GUS data fetch request from IP: #{request.remote_ip}"

          render json: {
            error: I18n.t("decidim.volunteering.registration.organizations.labels.gus.spam_detected",
                          default: "Request rejected. Please try again later.")
          }, status: :unprocessable_entity
        end

        def error_status_for(error)
          case error
          when "REGON number is required"
            :bad_request
          when "No data found for given REGON"
            :not_found
          else
            :internal_server_error
          end
        end
      end
    end
  end
end
