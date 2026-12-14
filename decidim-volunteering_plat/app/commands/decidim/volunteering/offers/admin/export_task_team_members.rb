# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic for exporting task team members.
        class ExportTaskTeamMembers < Decidim::Command
          # Public: Initializes the command.
          #
          # task_team - Current task team
          # form - A form object with the params.
          def initialize(task_team, form)
            @task_team = task_team
            @form = form
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form wasn't valid and we couldn't proceed.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) unless form.valid?

            members_to_export = determine_members_to_export
            return broadcast(:no_data) if members_to_export.empty?

            # Generate filename with sanitized task team name instead of ID
            team_name = Decidim::Volunteering::Export::ExportHelper.sanitize_filename(
              task_team.name
            )
            
            export_service = Decidim::Volunteering::Accounts::TaskTeamMembersExportService.new(
              members_to_export,
              format: form.format,
              filename_base: "zespol_#{team_name}",
              team: task_team,
              offer: task_team.offer
            )

            file_content = export_service.call

            broadcast(:ok, {
              content: file_content,
              filename: export_service.filename_with_extension,
              content_type: export_service.content_type
            })
          end

          private

          attr_reader :form, :task_team

          def determine_members_to_export
            case form.export_type
            when 'all'
              all_task_team_members
            when 'selected'
              selected_task_team_members
            else
              Decidim::Volunteering::Offers::OfferTaskTeamMember.none
            end
          end

          def all_task_team_members
            Decidim::Volunteering::Accounts::ProfileNameOrder.order_relation(
              task_team.members.includes(user: [:additional_data]),
              last_name: ->(member) { member.user&.additional_data&.last_name },
              first_name: ->(member) { member.user&.additional_data&.first_name },
              prefix: ->(member) { member.leader ? 0 : 1 }
            ).includes(user: [:additional_data])
          end

          def selected_task_team_members
            Decidim::Volunteering::Accounts::ProfileNameOrder.order_relation(
              task_team.members.includes(user: [:additional_data]).where(id: form.selected_ids),
              last_name: ->(member) { member.user&.additional_data&.last_name },
              first_name: ->(member) { member.user&.additional_data&.first_name },
              prefix: ->(member) { member.leader ? 0 : 1 }
            ).includes(user: [:additional_data])
          end
        end
      end
    end
  end
end
