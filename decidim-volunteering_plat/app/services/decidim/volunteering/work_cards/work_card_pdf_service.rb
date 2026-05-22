# frozen_string_literal: true

module Decidim
  module Volunteering
    module WorkCards
      # Service for generating PDF from work cards
      class WorkCardPdfService
        include ActionView::Helpers
        include Decidim::Volunteering::WorkCardsHelper
        
        def initialize(work_card, context = {})
          @work_card = work_card
          @context = context
          @controller = context[:controller]
          @organization = context[:organization]
        end
        
        # Generate PDF from work card content
        def generate_pdf
          html_content = prepare_html_content
          pdf_options = pdf_generation_options
          
          begin
            WickedPdf.new.pdf_from_string(html_content, pdf_options)
          rescue StandardError => e
            Rails.logger.error "Work card PDF generation failed: #{e.message}"
            raise e
          end
        end
        
        # Generate and send PDF as download
        def send_pdf_download
          pdf_data = generate_pdf
          return false unless pdf_data
          
          @controller.send_data(
            pdf_data,
            filename: pdf_filename,
            type: 'application/pdf',
            disposition: 'attachment'
          )
          
          true
        end
        
        private
        
        def prepare_html_content
          return work_card_html_template unless @controller
          
          # Use simple template rendering for work card
          work_card_html_template
        end
        
        def work_card_html_template
          user = @work_card.user
          offer = @work_card.offer
          user_data = user.additional_data
          entries = @work_card.work_card_entries.order(:start_date)
          total_hours = entries.sum(&:hours) || 0
          
          # Get position and task team information
          application = Decidim::Volunteering::Offers::OfferApplication.find_by(
            decidim_user_id: user.id,
            decidim_volunteering_offer_id: offer.id
          )
          
          positions = []
          task_teams = []
          
          if application
            positions = application.positions.map { |p| translated_attribute(p.title) }
            
            task_team_members = Decidim::Volunteering::Offers::OfferTaskTeamMember
                               .where(user: user)
                               .joins(:offer_task_team)
                               .where(decidim_volunteering_offer_task_teams: { decidim_volunteering_offer_id: offer.id })
            
            task_teams = task_team_members.map { |tm| translated_attribute(tm.offer_task_team.name) }
          end
          
          <<~HTML
            <!DOCTYPE html>
            <html>
            <head>
              <meta charset="UTF-8">
              <title>Karta Pracy Wolontariusza</title>
              <style>
                body {
                  font-family: 'DejaVu Sans', Arial, sans-serif;
                  font-size: 12px;
                  line-height: 1.4;
                  color: #333;
                  margin: 0;
                  padding: 20px;
                }
                .header {
                  text-align: center;
                  margin-bottom: 30px;
                  border-bottom: 2px solid #007bff;
                  padding-bottom: 20px;
                }
                .header h1 {
                  color: #007bff;
                  font-size: 24px;
                  margin: 0 0 5px 0;
                }
                .header .version {
                  font-size: 12px;
                  color: #666;
                  margin: 0 0 10px 0;
                }
                .header .organization {
                  font-size: 14px;
                  color: #666;
                  margin-top: 10px;
                }
                .section {
                  margin-bottom: 25px;
                }
                .section h2 {
                  background-color: #f8f9fa;
                  padding: 10px;
                  margin: 0 0 15px 0;
                  font-size: 16px;
                  color: #007bff;
                  border-left: 4px solid #007bff;
                }
                .info-grid {
                  display: table;
                  width: 100%;
                  border-collapse: collapse;
                }
                .info-row {
                  display: table-row;
                }
                .info-label, .info-value {
                  display: table-cell;
                  padding: 8px;
                  border-bottom: 1px solid #eee;
                }
                .info-label {
                  font-weight: bold;
                  width: 30%;
                  background-color: #f8f9fa;
                }
                .info-value {
                  width: 70%;
                }
                .entries-table {
                  width: 100%;
                  border-collapse: collapse;
                  margin-top: 10px;
                }
                .entries-table th,
                .entries-table td {
                  border: 1px solid #ddd;
                  padding: 8px;
                  text-align: left;
                }
                .entries-table th {
                  background-color: #007bff;
                  color: white;
                  font-weight: bold;
                }
                .entries-table tr:nth-child(even) {
                  background-color: #f9f9f9;
                }
                .total-hours {
                  text-align: right;
                  font-weight: bold;
                  font-size: 14px;
                  margin-top: 10px;
                  padding: 10px;
                  background-color: #e3f2fd;
                  border-radius: 4px;
                }
                .footer {
                  margin-top: 40px;
                  text-align: center;
                  font-size: 10px;
                  color: #666;
                  border-top: 1px solid #eee;
                  padding-top: 20px;
                }
              </style>
            </head>
            <body>
              <div class="header">
                <h1>Karta Pracy Wolontariusza</h1>
                #{@work_card.version > 1 ? "<div class=\"version\">Wersja #{@work_card.version}</div>" : ""}
                <div class="organization">#{translated_attribute(@organization&.name)}</div>
              </div>
              
              <div class="section">
                <h2>Dane Wolontariusza</h2>
                <div class="info-grid">
                  <div class="info-row">
                    <div class="info-label">Imię i nazwisko:</div>
                    <div class="info-value">#{user_data&.first_name} #{user_data&.last_name}</div>
                  </div>
                  <div class="info-row">
                    <div class="info-label">Email:</div>
                    <div class="info-value">#{user.email}</div>
                  </div>
                </div>
              </div>
              
              <div class="section">
                <h2>Informacje o Ofercie</h2>
                <div class="info-grid">
                  <div class="info-row">
                    <div class="info-label">Nazwa oferty:</div>
                    <div class="info-value">#{translated_attribute(offer.title)}</div>
                  </div>
                  <div class="info-row">
                    <div class="info-label">Organizator:</div>
                    <div class="info-value">#{offer.institution.name}</div>
                  </div>
                  #{positions.any? ? "
                  <div class=\"info-row\">
                    <div class=\"info-label\">Stanowiska:</div>
                    <div class=\"info-value\">#{positions.join(', ')}</div>
                  </div>" : ""}
                  #{task_teams.any? ? "
                  <div class=\"info-row\">
                    <div class=\"info-label\">Zespoły zadaniowe:</div>
                    <div class=\"info-value\">#{task_teams.join(', ')}</div>
                  </div>" : ""}
                </div>
              </div>
              
              <div class="section">
                <h2>Wpisy Karty Pracy</h2>
                #{entries.any? ? "
                <table class=\"entries-table\">
                  <thead>
                    <tr>
                      <th>Nazwa wydarzenia</th>
                      <th>Data rozpoczęcia</th>
                      <th>Data zakończenia</th>
                      <th>Liczba godzin</th>
                    </tr>
                  </thead>
                  <tbody>
                    #{entries.map do |entry|
                      event_name = entry.event_name.present? ? translated_attribute(entry.event_name) : 
                                  (entry.offer_event.present? ? translated_attribute(entry.offer_event.title) : "Brak nazwy")
                      
                      "<tr>
                        <td>#{event_name}</td>
                        <td>#{entry.start_date ? entry.start_date.strftime('%d.%m.%Y %H:%M') : '-'}</td>
                        <td>#{entry.end_date ? entry.end_date.strftime('%d.%m.%Y %H:%M') : '-'}</td>
                        <td>#{format_work_hours(entry.hours || 0)}</td>
                      </tr>"
                    end.join}
                  </tbody>
                </table>
                <div class=\"total-hours\">
                  Łączna liczba godzin: #{format_work_hours(total_hours)}
                </div>" : "
                <p style=\"font-style: italic; color: #666;\">Brak wpisów w karcie pracy.</p>"}
              </div>
              
              <div class="footer">
                <p>Dokument wygenerowany #{Time.current.strftime('%d.%m.%Y %H:%M')}</p>
                <p>Karta pracy utworzona #{@work_card.created_at.strftime('%d.%m.%Y %H:%M')}</p>
              </div>
            </body>
            </html>
          HTML
        end
        
        def pdf_generation_options
          {
            page_size: 'A4',
            encoding: 'UTF-8',
            margin: {
              top: '0.75in',
              bottom: '0.75in',
              left: '0.75in',
              right: '0.75in'
            },
            print_media_type: true,
            disable_smart_shrinking: true,
            enable_local_file_access: true,
            lowquality: false,
            dpi: 300
          }
        end
        
        def pdf_filename
          user_name = "#{@work_card.user.additional_data&.first_name}_#{@work_card.user.additional_data&.last_name}".gsub(/[^a-zA-Z0-9_-]/, '_')
          offer_name = translated_attribute(@work_card.offer.title).parameterize
          version_suffix = @work_card.version > 1 ? "_v#{@work_card.version}" : ""
          "karta_pracy_#{user_name}_#{offer_name}#{version_suffix}.pdf"
        end
        
        def translated_attribute(attribute)
          return '' unless attribute
          
          if attribute.is_a?(Hash)
            attribute[I18n.locale.to_s] || attribute[I18n.default_locale.to_s] || attribute.values.first
          else
            attribute.to_s
          end
        end
      end
    end
  end
end
