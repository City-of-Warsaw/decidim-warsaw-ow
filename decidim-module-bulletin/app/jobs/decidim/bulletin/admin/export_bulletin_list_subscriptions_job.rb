module Decidim
  module Bulletin
    module Admin
      class ExportBulletinListSubscriptionsJob < ApplicationJob
        include Sidekiq::Status::Worker
        queue_as :default

        def perform(bulletin_list, format)
          @bulletin_list = bulletin_list
          @format = format
          generate_file
        end

        private

        def generate_file
          case @format
          when "csv"
            export_csv
          when "xlsx"
            export_xlsx
          else
            raise "Unsupported format: #{@format}"
          end
        end

        def export_csv
          require "csv"

          timestamp = Time.current.strftime("%Y%m%d_%H%M%S")
          filename = "bulletin_subscribers_#{@bulletin_list.id}_#{timestamp}.csv"
          file_path = Rails.root.join("tmp", "exports", filename)

          FileUtils.mkdir_p(File.dirname(file_path))
          total_items_count = get_total_items_count
          total total_items_count # by default
          page_size = 50
          total_pages = total_items_count / page_size
          total_pages += 1 if total_items_count % page_size > 0
          CSV.open(file_path, "wb", encoding: "UTF-8") do |csv|
            csv << [
              "Imię",
              "Nazwisko",
              "Adres email",
              "Zgoda na przetwarzanie danych",
              "Potwierdzenie subskrypcji"
            ]
            i = 0
            Decidim::Bulletin::ListSubscription.where(bulletin_list_id: @bulletin_list.id, unsubscribed_at: nil).find_each(batch_size: 50) do |subscription, index|
              i += 1
              at(i)
              csv << [
                subscription.display_first_name || "",
                subscription.display_last_name || "",
                subscription.display_email,
                subscription.display_gdpr_accepted ? "Tak" : "Nie",
                subscription.confirmed_at != nil ? "Tak" : "Nie"
              ]
            end
          end
          store file_path:,
                completed_at: Time.current.iso8601,
                message: "Export completed successfully"
        end

        def export_xlsx
          require "caxlsx"

          timestamp = Time.current.strftime("%Y%m%d_%H%M%S")
          filename = "bulletin_subscribers_#{@bulletin_list.id}_#{timestamp}.xlsx"
          file_path = Rails.root.join("tmp", "exports", filename)

          FileUtils.mkdir_p(File.dirname(file_path))
          total_items_count = get_total_items_count
          total total_items_count # by default
          page_size = 50
          total_pages = total_items_count / page_size
          total_pages += 1 if total_items_count % page_size > 0

          Axlsx::Package.new do |package|
            package.workbook.add_worksheet(name: "Subskrybenci") do |sheet|
              # Add header row with styling
              header_style = sheet.styles.add_style(
                bg_color: "FF0066CC",
                fg_color: "FFFFFFFF",
                b: true,
                border: { style: :thin, color: "FF000000" },
                alignment: { horizontal: :center }
              )
              sheet.add_row [
                "Imię",
                "Nazwisko",
                "Adres email",
                "Zgoda na przetwarzanie danych",
                "Potwierdzenie subskrypcji"
              ], style: header_style

              # Add data rows
              i = 0
              Decidim::Bulletin::ListSubscription.where(bulletin_list_id: @bulletin_list.id, unsubscribed_at: nil).find_each(batch_size: 50) do |subscription, index|
                i += 1
                at(i)
                sheet.add_row [
                  subscription.display_first_name || "",
                  subscription.display_last_name || "",
                  subscription.display_email,
                  subscription.display_gdpr_accepted ? "Tak" : "Nie",
                  subscription.confirmed_at != nil ? "Tak" : "Nie"
                ]
              end
              # Auto-fit columns
              sheet.column_widths 20, 20, 40, 40
            end
            # Save the file
            package.serialize(file_path.to_s)
          end

          store file_path:,
                completed_at: Time.current.iso8601,
                message: "Export completed successfully"
        end

        private

        def get_total_items_count
          items_count = Decidim::Bulletin::ListSubscription
                        .where(bulletin_list_id: @bulletin_list.id, unsubscribed_at: nil)
                        .count
        end
      end
    end
  end
end
