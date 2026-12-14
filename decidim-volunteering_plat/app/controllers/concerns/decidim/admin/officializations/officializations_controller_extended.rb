# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      module OfficializationsControllerExtended
        extend ActiveSupport::Concern

        EXPORT_FORMATS = %w(csv xlsx).freeze

        included do
          private

          def filtered_collection
            paginate(ordered_participants)
          end

          public

          def export
            enforce_permission_to :read, :officialization

            export_format = params[:export_format].to_s.downcase
            unless EXPORT_FORMATS.include?(export_format)
              head :unprocessable_content
              return
            end

            users = ordered_participants

            result = UsersExportService.new(users:, format: export_format).call
            log_users_export(export_format, users.size)
            content = export_format == "csv" ? "\uFEFF#{result[:content]}" : result[:content]

            send_data content,
                      filename: result[:filename],
                      type: result[:content_type],
                      disposition: "attachment"
          end

          def collection
            # Fix N+1: Include additional_data to avoid N+1 queries in index view
            @collection ||= current_organization.users.not_deleted.left_outer_joins(:user_moderation)
                                                .where.not(admin: true)
                                                .includes(:additional_data)
          end
          
          # Admin action to disable MFA for a user
          def disable_multi_factor
            user = Decidim::User.find(params[:id])
            
            enforce_permission_to(:update, :user, user: user)
            
            if user.additional_data&.mfa_enabled?
              service = Decidim::Volunteering::MultiFactorAuthService.new(user.additional_data)
              result = service.admin_force_disable(current_user)
              
              if result.success?
                flash[:success] = t("decidim.volunteering.admin.users.disable_multi_factor.success", user_name: user.name)
              else
                flash[:alert] = t("decidim.volunteering.admin.users.disable_multi_factor.error")
              end
            else
              flash[:alert] = t("decidim.volunteering.admin.users.disable_multi_factor.not_enabled")
            end
            
            redirect_to decidim_admin.officializations_path
          end
        end

        private

        # Name columns are encrypted, so those sorts are applied on decrypted values.
        # A blank sort stays email ascending. Every other sort stays on the Ransack relation.
        def ordered_participants
          relation = query.result.includes(:additional_data)
          sort = participant_name_sort
          return participants_ordered_by_name(relation, sort) if sort
          return relation.reorder(Decidim::User.arel_table[:email].asc) if participant_sort_blank?

          relation
        end

        def participant_sort_blank?
          Array(ransack_params[:s]).first.blank?
        end

        def participant_name_sort
          raw = Array(ransack_params[:s]).first.to_s.strip.downcase
          match = raw.match(/\Aadditional_data_(first_name|last_name)\s+(asc|desc)\z/)
          return if match.nil?

          { column: match[1].to_sym, direction: match[2].to_sym }
        end

        def participants_ordered_by_name(relation, sort)
          primary, secondary = profile_name_readers(sort[:column])
          records = relation.unscope(:order).to_a.uniq(&:id)
          sorted = Decidim::Volunteering::Accounts::ProfileNameOrder.sort_records(
            records,
            last_name: primary,
            first_name: secondary,
            direction: sort[:direction]
          )
          Decidim::Volunteering::Offers::OfferApplicationNameOrder.preserve(
            sorted,
            model: Decidim::User
          ).includes(:additional_data)
        end

        # ProfileNameOrder compares the last_name reader first, then the first_name reader.
        def profile_name_readers(column)
          last_name = ->(user) { user.additional_data&.last_name }
          first_name = ->(user) { user.additional_data&.first_name }
          return [last_name, first_name] if column == :last_name

          [first_name, last_name]
        end

        def log_users_export(export_format, records_count)
          Decidim::ActionLogger.log(
            "export_users",
            current_user,
            current_organization,
            nil,
            {
              visibility: "admin-only",
              export_format:,
              filters: export_filters,
              records_count:
            }
          )
        end

        def export_filters
          ransack_params.slice(
            :email_or_additional_data_first_name_or_additional_data_last_name_cont,
            :blocked_at_null,
            :with_role,
            :s
          )
        end
      end
    end
  end
end
