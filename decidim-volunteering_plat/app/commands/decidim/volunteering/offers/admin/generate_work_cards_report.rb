# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Command to generate work cards reports
        class GenerateWorkCardsReport < Decidim::Command
          def initialize(form, work_card_ids, context = {})
            @form = form
            @work_card_ids = work_card_ids
            @context = context
          end

          def call
            return broadcast(:invalid) if @form.invalid?

            validate_work_cards!
            validate_date_range!
            
            work_cards = get_work_cards
            return broadcast(:no_approved_work_cards) if work_cards.empty?

            validate_work_cards_have_entries!

            generate_report(work_cards)
          rescue StandardError => e
            Rails.logger.error "Work cards report generation failed: #{e.message}"
            broadcast(:error, e.message)
          end

          private

          def validate_work_cards!
            return if @work_card_ids.present? && @work_card_ids.any?
            
            broadcast(:no_work_cards_selected)
          end

          def validate_date_range!
            return unless @form.date_from && @form.date_to
            return if @form.date_from <= @form.date_to

            broadcast(:invalid_date_range)
          end

          def get_work_cards
            Decidim::Volunteering::WorkCard
              .where(id: @work_card_ids)
              .where(status: 'final') # Only approved work cards
              .includes(:user, :offer, :work_card_entries)
          end

          def validate_work_cards_have_entries!
            work_cards = get_work_cards
            
            # Separate cards with and without entries
            cards_without_entries = []
            cards_with_entries = []
            
            work_cards.each do |work_card|
              filtered_entries = work_card.work_card_entries
                                         .where(
                                           start_date: @form.date_from.beginning_of_day..@form.date_to.end_of_day
                                         )
              if filtered_entries.any?
                cards_with_entries << work_card
              else
                cards_without_entries << work_card
              end
            end

            # Only broadcast error if NO cards have entries in the date range
            if cards_with_entries.empty?
              # Get unique user names (in case same user has multiple work cards)
              unique_users = cards_without_entries.map do |work_card|
                user_data = work_card.user.additional_data
                [user_data&.first_name, user_data&.last_name]
              end.uniq
              
              all_user_names = unique_users.map { |first_name, last_name| "#{first_name} #{last_name}" }.join(', ')
              
              broadcast(:no_entries_in_date_range, all_user_names)
            end
          end

          def generate_report(work_cards)
            service = Decidim::Volunteering::WorkCards::WorkCardsReportService.new(
              start_date: @form.date_from,
              end_date: @form.date_to,
              format: @form.format,
              work_card_ids: @work_card_ids,
              offer: @context[:offer]
            )

            content = service.call
            if content
              report_data = {
                content: content,
                filename: service.filename,
                content_type: service.content_type
              }
              broadcast(:ok, report_data)
            else
              broadcast(:error, "Failed to generate report")
            end
          end
        end
      end
    end
  end
end
