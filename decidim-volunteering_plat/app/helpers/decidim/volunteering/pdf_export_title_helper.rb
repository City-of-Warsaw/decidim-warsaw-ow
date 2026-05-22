# frozen_string_literal: true

module Decidim
  module Volunteering
    # Helper module for generating PDF export titles
    module PdfExportTitleHelper
      include Decidim::TranslatableAttributes
      include ActionView::Helpers::TranslationHelper

      # Generate title for event registrations export
      def build_event_registrations_title(event:, offer:, count:, block: nil)
        event_title = translated_attribute(event.title)
        offer_title = translated_attribute(offer.title)
        
        # Format event time (date + hours) using the same format as in the show view
        # If we have a specific block, use its times; otherwise use event's aggregated times
        if block.present?
          start_time = block.start_at
          end_time = block.end_at
          block_title = translated_attribute(block.title)
        else
          start_time = event.event_start_time
          end_time = event.event_end_time
          block_title = nil
        end
        
        time_info = if start_time.present?
          start_formatted = start_time.strftime('%d.%m.%Y, %H:%M')
          
          if end_time.present? && end_time != start_time
            if end_time.to_date != start_time.to_date
              # Different days - show full date and time for both
              end_formatted = end_time.strftime('%d.%m.%Y, %H:%M')
              "#{start_formatted} - #{end_formatted}"
            else
              # Same day - show only time for end
              end_formatted = end_time.strftime('%H:%M')
              "#{start_formatted} - #{end_formatted}"
            end
          else
            start_formatted
          end
        else
          I18n.t('decidim.volunteering.pdf_titles.event_registrations.time_not_specified')
        end
        
        <<~HTML
          <div class="header">
            <h1>#{I18n.t('decidim.volunteering.pdf_titles.event_registrations.title')}</h1>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.event_registrations.section_info')}</h2>
            <div class="info-grid">
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.event_registrations.event')}:</div>
                <div class="info-value">#{html_escape(event_title)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.event_registrations.offer')}:</div>
                <div class="info-value">#{html_escape(offer_title)}</div>
              </div>
              #{block_title.present? ? "<div class=\"info-row\"><div class=\"info-label\">#{I18n.t('decidim.volunteering.pdf_titles.event_registrations.block')}:</div><div class=\"info-value\">#{html_escape(block_title)}</div></div>" : ''}
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.event_registrations.event_time')}:</div>
                <div class="info-value">#{time_info}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.common.export_date')}:</div>
                <div class="info-value">#{I18n.l(Date.current, format: :long)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.event_registrations.count')}:</div>
                <div class="info-value">#{count}</div>
              </div>
            </div>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.event_registrations.section_participants')}</h2>
          </div>
        HTML
      end

      # Generate title for event participants export
      def build_event_participants_title(event:, count:)
        event_title = translated_attribute(event.title)
        category = I18n.t("decidim.volunteering.events.categories.#{event.main_category}", default: event.main_category)
        location = event.online? ? I18n.t('decidim.volunteering.pdf_titles.event_participants.online') : event.address
        
        date_info = if event.event_start_date.to_date == event.event_end_date.to_date
          I18n.l(event.event_start_date.to_date, format: :long)
        else
          "#{I18n.l(event.event_start_date.to_date, format: :long)} - #{I18n.l(event.event_end_date.to_date, format: :long)}"
        end
        
        <<~HTML
          <div class="header">
            <h1>#{I18n.t('decidim.volunteering.pdf_titles.event_participants.title')}</h1>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_info')}</h2>
            <div class="info-grid">
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.event_participants.event')}:</div>
                <div class="info-value">#{html_escape(event_title)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.event_participants.category')}:</div>
                <div class="info-value">#{category}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.event_participants.date')}:</div>
                <div class="info-value">#{date_info}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.event_participants.location')}:</div>
                <div class="info-value">#{html_escape(location)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.common.export_date')}:</div>
                <div class="info-value">#{I18n.l(Date.current, format: :long)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.event_participants.count')}:</div>
                <div class="info-value">#{count}</div>
              </div>
            </div>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_list')}</h2>
          </div>
        HTML
      end

      # Generate title for volunteer applications export
      def build_volunteer_applications_title(offer:, count:)
        offer_title = translated_attribute(offer.title)
        institution_name = offer.institution.name
        
        <<~HTML
          <div class="header">
            <h1>#{I18n.t('decidim.volunteering.pdf_titles.volunteer_applications.title')}</h1>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_info')}</h2>
            <div class="info-grid">
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_applications.offer')}:</div>
                <div class="info-value">#{html_escape(offer_title)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_applications.organizer')}:</div>
                <div class="info-value">#{html_escape(institution_name)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.common.export_date')}:</div>
                <div class="info-value">#{I18n.l(Date.current, format: :long)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_applications.count')}:</div>
                <div class="info-value">#{count}</div>
              </div>
            </div>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_list')}</h2>
          </div>
        HTML
      end

      # Generate title for accepted volunteers export
      def build_accepted_volunteers_title(offer:, count:)
        offer_title = translated_attribute(offer.title)
        institution_name = offer.institution.name
        
        <<~HTML
          <div class="header">
            <h1>#{I18n.t('decidim.volunteering.pdf_titles.accepted_volunteers.title')}</h1>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_info')}</h2>
            <div class="info-grid">
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.accepted_volunteers.offer')}:</div>
                <div class="info-value">#{html_escape(offer_title)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.accepted_volunteers.organizer')}:</div>
                <div class="info-value">#{html_escape(institution_name)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.common.export_date')}:</div>
                <div class="info-value">#{I18n.l(Date.current, format: :long)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.accepted_volunteers.count')}:</div>
                <div class="info-value">#{count}</div>
              </div>
            </div>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_list')}</h2>
          </div>
        HTML
      end

      # Generate title for task team members export
      def build_task_team_members_title(team:, offer:, count:)
        team_name = team.name
        offer_title = translated_attribute(offer.title)
        
        <<~HTML
          <div class="header">
            <h1>#{I18n.t('decidim.volunteering.pdf_titles.task_team_members.title')}</h1>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_info')}</h2>
            <div class="info-grid">
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.task_team_members.team')}:</div>
                <div class="info-value">#{html_escape(team_name)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.task_team_members.offer')}:</div>
                <div class="info-value">#{html_escape(offer_title)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.common.export_date')}:</div>
                <div class="info-value">#{I18n.l(Date.current, format: :long)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.task_team_members.count')}:</div>
                <div class="info-value">#{count}</div>
              </div>
            </div>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_list')}</h2>
          </div>
        HTML
      end

      # Generate title for volunteer details (card) export
      def build_volunteer_card_title(application:, offer:)
        volunteer_name = "#{application.first_name} #{application.last_name}"
        offer_title = translated_attribute(offer.title)
        institution_name = offer.institution.name
        positions = application.positions.map { |pos| translated_attribute(pos.title) }.join(', ')
        
        teams = application.user.task_teams
                           .joins(:offer_task_team)
                           .where(decidim_volunteering_offer_task_teams: { decidim_volunteering_offer_id: offer.id })
                           .map { |member| member.offer_task_team.name }
                           .join(', ')
        
        <<~HTML
          <div class="header">
            <h1>#{I18n.t('decidim.volunteering.pdf_titles.volunteer_card.title')}</h1>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_info')}</h2>
            <div class="info-grid">
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_card.volunteer_name')}:</div>
                <div class="info-value">#{html_escape(volunteer_name)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_card.offer')}:</div>
                <div class="info-value">#{html_escape(offer_title)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_card.organizer')}:</div>
                <div class="info-value">#{html_escape(institution_name)}</div>
              </div>
              #{positions.present? ? "<div class=\"info-row\"><div class=\"info-label\">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_card.positions')}:</div><div class=\"info-value\">#{html_escape(positions)}</div></div>" : ''}
              #{teams.present? ? "<div class=\"info-row\"><div class=\"info-label\">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_card.teams')}:</div><div class=\"info-value\">#{html_escape(teams)}</div></div>" : ''}
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.common.export_date')}:</div>
                <div class="info-value">#{I18n.l(Date.current, format: :long)}</div>
              </div>
            </div>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_data')}</h2>
          </div>
        HTML
      end

      # Generate title for survey answers export
      def build_survey_answers_title(survey:, count:)
        survey_title = translated_attribute(survey.questionnaire.title).presence || 
                      translated_attribute(survey.title).presence || 
                      I18n.t('decidim.volunteering.pdf_titles.survey_answers.default_title')
        
        survey_type = survey.personal? ? 
                     I18n.t('decidim.volunteering.pdf_titles.survey_answers.personal') : 
                     I18n.t('decidim.volunteering.pdf_titles.survey_answers.anonymous')
        
        <<~HTML
          <div class="header">
            <h1>#{I18n.t('decidim.volunteering.pdf_titles.survey_answers.title')}</h1>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_info')}</h2>
            <div class="info-grid">
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.survey_answers.survey')}:</div>
                <div class="info-value">#{html_escape(survey_title)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.survey_answers.type')}:</div>
                <div class="info-value">#{survey_type}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.common.export_date')}:</div>
                <div class="info-value">#{I18n.l(Date.current, format: :long)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.survey_answers.count')}:</div>
                <div class="info-value">#{count}</div>
              </div>
            </div>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_answers')}</h2>
          </div>
        HTML
      end

      # Generate title for work cards report
      def build_work_cards_report_title(start_date:, end_date:, cards_count:, total_hours:, offer: nil)
        offer_info = if offer.present?
          <<~HTML
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.work_cards_report.offer_name')}:</div>
                <div class="info-value">#{translated_attribute(offer.title)}</div>
              </div>
          HTML
        else
          ""
        end

        <<~HTML
          <div class="header">
            <h1>#{I18n.t('decidim.volunteering.pdf_titles.work_cards_report.title')}</h1>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_info')}</h2>
            <div class="info-grid">
              #{offer_info}
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.work_cards_report.period')}:</div>
                <div class="info-value">#{I18n.l(start_date, format: :long)} - #{I18n.l(end_date, format: :long)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.common.export_date')}:</div>
                <div class="info-value">#{I18n.l(Date.current, format: :long)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.work_cards_report.cards_count')}:</div>
                <div class="info-value">#{cards_count}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.work_cards_report.total_hours')}:</div>
                <div class="info-value">#{total_hours}</div>
              </div>
            </div>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_report')}</h2>
          </div>
        HTML
      end

      # Generate title for volunteer data export (RODO)
      def build_volunteer_data_export_title(volunteer:)
        volunteer_name = "#{volunteer.additional_data&.first_name} #{volunteer.additional_data&.last_name}"
        
        <<~HTML
          <div class="header">
            <h1>#{I18n.t('decidim.volunteering.pdf_titles.volunteer_data_export.title')}</h1>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_info')}</h2>
            <div class="info-grid">
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_data_export.volunteer_name')}:</div>
                <div class="info-value">#{html_escape(volunteer_name)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_data_export.email')}:</div>
                <div class="info-value">#{html_escape(volunteer.email)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.common.export_date')}:</div>
                <div class="info-value">#{I18n.l(Date.current, format: :long)}</div>
              </div>
              <div class="info-row">
                <div class="info-label">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_data_export.scope')}:</div>
                <div class="info-value">#{I18n.t('decidim.volunteering.pdf_titles.volunteer_data_export.scope_text')}</div>
              </div>
            </div>
          </div>
          
          <div class="section">
            <h2>#{I18n.t('decidim.volunteering.pdf_titles.common.section_data')}</h2>
          </div>
        HTML
      end

      private

      def html_escape(text)
        ERB::Util.html_escape(text.to_s)
      end
    end
  end
end
