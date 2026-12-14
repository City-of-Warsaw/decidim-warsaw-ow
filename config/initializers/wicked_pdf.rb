# frozen_string_literal: true

# WickedPdf Global Configuration
WickedPdf.silence_deprecations = true
WickedPdf.config = {
  # Path to the wkhtmltopdf executable
  exe_path: '/usr/bin/wkhtmltopdf', # Use system-installed wkhtmltopdf

  # Layout file to be used for all PDF views
  layout: 'pdf.html.erb',

  # Using wkhtmltopdf without an X server
  use_xvfb: Rails.env.production?,

  # Common options for PDF generation
  page_size: 'A4',
  dpi: 300,
  margin: {
    top: '0.75in',
    bottom: '0.75in',
    left: '0.75in',
    right: '0.75in'
  },
  encoding: 'UTF-8',
  print_media_type: true,
  disable_smart_shrinking: true,
  enable_local_file_access: true,
  
  # Allow local file access for stylesheets and images
  allow: Rails.root.join('app', 'assets').to_s
}

# Fallback configuration for different environments
if Rails.env.production? && File.exist?('/usr/bin/wkhtmltopdf')
  # Production environment with system wkhtmltopdf
  WickedPdf.config[:exe_path] = '/usr/bin/wkhtmltopdf'
elsif !File.exist?('/usr/bin/wkhtmltopdf')
  # Development or environment without system wkhtmltopdf
  if Gem.loaded_specs['wkhtmltopdf-binary']
    begin
      gem_path = Gem.bin_path('wkhtmltopdf-binary', 'wkhtmltopdf')
      WickedPdf.config[:exe_path] = gem_path if File.exist?(gem_path)
    rescue Gem::Exception
      # Gem binary not available for this platform
      Rails.logger.warn "wkhtmltopdf-binary gem not compatible with current platform"
    end
  end
end

Rails.logger.info "WickedPdf configured to use: #{WickedPdf.config[:exe_path]}"