# frozen_string_literal: true

require 'csv'
require 'caxlsx'

module Decidim
  # Universal service for exporting data to CSV, XLS, and PDF formats
  class DataExportService
    include ActionView::Helpers::TagHelper
    include ActionView::Helpers::TextHelper

    attr_reader :data, :headers, :format, :filename, :text_columns, :title

    def initialize(data:, headers:, format:, filename:, text_columns: [], title: nil)
      @data = data
      @headers = headers
      @format = format.to_s.downcase
      @filename = filename
      @text_columns = text_columns
      @title = title
    end

    def call
      case format
      when 'csv'
        generate_csv
      when 'xls', 'xlsx'
        generate_excel
      when 'pdf'
        generate_pdf
      else
        raise ArgumentError, "Unsupported format: #{format}"
      end
    end

    def content_type
      case format
      when 'csv'
        'text/csv'
      when 'xls', 'xlsx'
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
      when 'pdf'
        'application/pdf'
      end
    end

    def file_extension
      case format
      when 'csv'
        'csv'
      when 'xls', 'xlsx'
        'xlsx'
      when 'pdf'
        'pdf'
      end
    end

    def filename_with_extension
      "#{filename}.#{file_extension}"
    end

    private

    def generate_csv
      CSV.generate(headers: true, encoding: 'UTF-8') do |csv|
        csv << headers
        data.each do |row|
          csv << row
        end
      end
    end

    def generate_excel
      package = Axlsx::Package.new
      workbook = package.workbook
      
      # Create text format style for cells that should be treated as text
      text_style = workbook.styles.add_style(format_code: "@")
      
      workbook.add_worksheet(name: "Data") do |sheet|
        # Add headers with bold formatting
        sheet.add_row headers, style: workbook.styles.add_style(b: true)
        
        # Add data rows
        data.each do |row|
          # Create the row with proper cell types for text columns
          row_values = []
          row_types = []
          row_styles = []
          
          row.each_with_index do |cell, index|
            row_values << (cell.present? ? cell.to_s : cell)
            
            if text_columns.include?(index) && cell.present?
              # Force string type for text columns to preserve leading zeros
              row_types << :string
              row_styles << text_style
            else
              row_types << nil
              row_styles << nil
            end
          end
          
          # Add row with specified types and styles
          sheet.add_row row_values, types: row_types, style: row_styles
        end
      end
      
      package.to_stream.read
    end

    def generate_pdf
      html_content = build_html_table
      
      WickedPdf.new.pdf_from_string(
        html_content,
        pdf_options
      )
    end

    def build_html_table
      num_columns = headers.size
      column_width = (100.0 / num_columns).round(2)
      font_size = case num_columns
                  when 1..3 then { body: '12px', header: '12px', cell: '11px' }
                  when 4..6 then { body: '11px', header: '11px', cell: '10px' }
                  when 7..10 then { body: '10px', header: '10px', cell: '9px' }
                  else { body: '9px', header: '9px', cell: '8px' }
                  end
      
      html = <<~HTML
        <!DOCTYPE html>
        <html>
        <head>
          <meta charset="UTF-8">
          <style>
            body { 
              font-family: 'DejaVu Sans', Arial, sans-serif; 
              font-size: #{font_size[:body]};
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
              margin: 0;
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
              margin-bottom: 15px;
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
              color: #555;
            }
            .info-value {
              width: 70%;
            }
            table { 
              width: 100%; 
              border-collapse: collapse; 
              table-layout: fixed;
              margin-top: 10px;
            }
            th, td { 
              border: 1px solid #ddd; 
              padding: 8px; 
              text-align: left;
              word-wrap: break-word;
              overflow-wrap: break-word;
              hyphens: auto;
              vertical-align: top;
              width: #{column_width}%;
            }
            th { 
              background-color: #007bff;
              color: white;
              font-weight: bold;
              font-size: #{font_size[:header]};
            }
            td {
              font-size: #{font_size[:cell]};
              line-height: 1.3;
            }
            tr:nth-child(even) { 
              background-color: #f9f9f9; 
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
      HTML

      # Add title section if title is provided
      if title.present?
        html += title
      end

      html += <<~HTML
          <table>
            <thead>
              <tr>
      HTML

      headers.each do |header|
        html += "        <th>#{html_escape(header)}</th>\n"
      end

      html += <<~HTML
              </tr>
            </thead>
            <tbody>
      HTML

      data.each do |row|
        html += "      <tr>\n"
        row.each do |cell|
          html += "        <td>#{html_escape(cell.to_s)}</td>\n"
        end
        html += "      </tr>\n"
      end

      html += <<~HTML
            </tbody>
          </table>
          
          <div class="footer">
            <p>Dokument wygenerowany #{Time.current.strftime('%d.%m.%Y %H:%M')}</p>
          </div>
        </body>
        </html>
      HTML

      html
    end

    def pdf_options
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
        dpi: 300,
        orientation: 'Portrait', # Vertical orientation
        zoom: 1.0
      }
    end

    def html_escape(text)
      ERB::Util.html_escape(text)
    end
  end
end
