module Decidim
  module Volunteering
    module WorkCards
      class WorkCardsReportService
        include Decidim::TranslatableAttributes
        include Decidim::Volunteering::WorkCardsHelper
        include Decidim::Volunteering::PdfExportTitleHelper

        SUPPORTED_FORMATS = %w[pdf xls xlsx csv].freeze

        attr_reader :filename, :content_type

        def initialize(start_date:, end_date:, format:, work_card_ids: nil, offer: nil)
          @start_date = start_date
          @end_date = end_date
          @format = format
          @work_card_ids = work_card_ids
          @offer = offer
          @date_from = start_date.strftime("%Y%m%d")
          @date_to = end_date.strftime("%Y%m%d")
          
          # Fix N+1: Include user and additional_data associations to avoid N+1 queries
          @work_cards = if @work_card_ids.present?
                          Decidim::Volunteering::WorkCard.where(id: @work_card_ids)
                                                        .visible_to_volunteers
                                                        .includes(:work_card_entries, user: :additional_data)
                        else
                          Decidim::Volunteering::WorkCard.where(
                            created_at: @start_date.beginning_of_day..@end_date.end_of_day
                          ).visible_to_volunteers
                          .includes(:work_card_entries, user: :additional_data)
                        end
        end

        def call
          return nil unless SUPPORTED_FORMATS.include?(@format)

          result = case @format
                   when "pdf"
                     generate_pdf_report
                   when "xls", "xlsx"
                     generate_xls_report
                   when "csv"
                     generate_csv_report
                   end

          if result
            @filename = result[:filename]
            @content_type = result[:content_type]
            result[:content]
          else
            nil
          end
        end

        private

        def generate_pdf_report
          filename = "karty_pracy_#{@date_from}_#{@date_to}.pdf"
          
          export_data = prepare_export_data
          
          # Calculate total hours
          total_hours = export_data[:rows].sum { |row| row[4].to_f }
          
          title = build_work_cards_report_title(
            start_date: @start_date,
            end_date: @end_date,
            cards_count: @work_cards.count,
            total_hours: format_work_hours(total_hours),
            offer: @offer
          )
          
          pdf_content = Decidim::DataExportService.new(
            data: export_data[:rows],
            headers: export_data[:headers],
            format: "pdf",
            filename: "karty_pracy_#{@date_from}_#{@date_to}",
            title: title
          ).call

          {
            content: pdf_content,
            filename: filename,
            content_type: 'application/pdf'
          }
        end

        def generate_xls_report
          filename = "karty_pracy_#{@date_from}_#{@date_to}.xlsx"
          
          export_data = prepare_export_data
          
          xlsx_content = Decidim::DataExportService.new(
            data: export_data[:rows],
            headers: export_data[:headers],
            format: "xls",
            filename: "karty_pracy_#{@date_from}_#{@date_to}"
          ).call

          {
            content: xlsx_content,
            filename: filename,
            content_type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
          }
        end

        def generate_csv_report
          filename = "karty_pracy_#{@date_from}_#{@date_to}.csv"
          
          export_data = prepare_export_data
          
          csv_content = Decidim::DataExportService.new(
            data: export_data[:rows],
            headers: export_data[:headers],
            format: "csv",
            filename: "karty_pracy_#{@date_from}_#{@date_to}"
          ).call

          {
            content: csv_content,
            filename: filename,
            content_type: 'text/csv'
          }
        end

        def prepare_export_data
          headers = [
            "Imię i nazwisko",
            "Email", 
            "Data rozpoczęcia",
            "Data zakończenia",
            "Liczba godzin",
            "Nazwa wydarzenia",
            "Status"
          ]

          rows = []
          
          @work_cards.each do |work_card|
            entries = filtered_entries_for_work_card(work_card)
            
            user_full_name = if work_card.user.additional_data&.first_name.present? && work_card.user.additional_data&.last_name.present?
                               "#{work_card.user.additional_data.first_name} #{work_card.user.additional_data.last_name}"
                             else
                               work_card.user.name
                             end
            
            entries.each do |entry|
              rows << [
                user_full_name,
                work_card.user.email,
                formatted_datetime(entry.start_date),
                formatted_datetime(entry.end_date),
                format_work_hours(entry.hours || 0),
                translated_attribute(entry.event_name) || "",
                I18n.t("decidim.volunteering.admin.work_cards.#{work_card.status}")
              ]
            end
          end

          { headers: headers, rows: rows }
        end

        def generate_html_for_pdf
          export_data = prepare_export_data
          
          # Calculate how many work cards actually have entries in the date range
          work_cards_with_entries = @work_cards.select do |work_card|
            filtered_entries_for_work_card(work_card).any?
          end
          
          html = <<~HTML
            <!DOCTYPE html>
            <html>
            <head>
              <meta charset="UTF-8">
              <title>Raport kart pracy</title>
              <style>
                body { font-family: Arial, sans-serif; font-size: 12px; }
                h1 { text-align: center; margin-bottom: 30px; }
                table { width: 100%; border-collapse: collapse; }
                th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
                th { background-color: #f2f2f2; font-weight: bold; }
                .summary { margin-bottom: 20px; }
              </style>
            </head>
            <body>
              <h1>Raport kart pracy</h1>
              <div class="summary">
                <p><strong>Okres:</strong> #{formatted_date(@start_date)} - #{formatted_date(@end_date)}</p>
                <p><strong>Liczba kart pracy z wpisami:</strong> #{work_cards_with_entries.count}</p>
                <p><strong>Całkowita liczba wpisów:</strong> #{export_data[:rows].count}</p>
                <p><strong>Data wygenerowania:</strong> #{formatted_date(Date.current)}</p>
              </div>
              
              <table>
                <thead>
                  <tr>
          HTML

          export_data[:headers].each do |header|
            html += "          <th>#{header}</th>\n"
          end

          html += <<~HTML
                  </tr>
                </thead>
                <tbody>
          HTML

          export_data[:rows].each do |row|
            html += "        <tr>\n"
            row.each do |cell|
              html += "          <td>#{cell}</td>\n"
            end
            html += "        </tr>\n"
          end

          html += <<~HTML
                </tbody>
              </table>
            </body>
            </html>
          HTML

          html
        end

        def filtered_entries_for_work_card(work_card)
          work_card.work_card_entries.where(
            start_date: @start_date.beginning_of_day..@end_date.end_of_day
          ).order(:start_date)
        end

        def formatted_date(date)
          return "" unless date
          date.strftime("%d.%m.%Y")
        end

        def formatted_time(time)
          return "" unless time
          time.strftime("%H:%M")
        end

        def formatted_datetime(datetime)
          return "" unless datetime
          datetime.strftime("%d.%m.%Y %H:%M")
        end
      end
    end
  end
end