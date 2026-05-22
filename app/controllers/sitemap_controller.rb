# frozen_string_literal: true

require 'fileutils'
require 'zlib'
require 'stringio'

class SitemapController < ApplicationController
  def index
    # Try to serve the compressed version first
    sitemap_path = Rails.root.join('public', 'sitemap.xml.gz')
    
    if File.exist?(sitemap_path)
      send_file sitemap_path, type: 'application/gzip', disposition: 'inline'
    else
      # Generate sitemap if it doesn't exist
      generate_sitemap
      
      if File.exist?(sitemap_path)
        send_file sitemap_path, type: 'application/gzip', disposition: 'inline'
      else
        render plain: 'Sitemap not found', status: 404
      end
    end
  end

  def xml
    # Serve uncompressed XML version
    sitemap_path = Rails.root.join('public', 'sitemap.xml')
    
    if File.exist?(sitemap_path)
      send_file sitemap_path, type: 'application/xml', disposition: 'inline'
    else
      # Generate sitemap if it doesn't exist
      generate_sitemap
      
      if File.exist?(sitemap_path)
        send_file sitemap_path, type: 'application/xml', disposition: 'inline'
      else
        render plain: 'Sitemap not found', status: 404
      end
    end
  end

  private

  def generate_sitemap
    # Generate sitemap using multiple fallback methods
    begin
      # Method 1: Try loading rake tasks and using rake task
      begin
        Rails.application.load_tasks unless Rake::Task.tasks.any?
        if Rake::Task.task_defined?('sitemap:refresh')
          Rake::Task['sitemap:refresh'].invoke
          Rails.logger.info "Sitemap generated using rake task"
          return
        end
      rescue => e
        Rails.logger.warn "Rake task method failed: #{e.message}, trying direct generation"
      end
      
      # Method 2: Direct SitemapGenerator call
      Rails.logger.info "Generating sitemap directly with SitemapGenerator"
      
      # Load sitemap configuration
      load Rails.root.join('config', 'sitemap.rb')
      
      # Generate the sitemap
      SitemapGenerator::Sitemap.verbose = false
      SitemapGenerator::Sitemap.create
      
      # Copy generated files to public directory
      tmp_sitemap_path = Rails.root.join('tmp', 'sitemaps', 'sitemap.xml.gz')
      public_sitemap_path = Rails.root.join('public', 'sitemap.xml.gz')
      public_sitemaps_dir = Rails.root.join('public', 'sitemaps')
      
      if File.exist?(tmp_sitemap_path)
        # Ensure public/sitemaps directory exists
        FileUtils.mkdir_p(public_sitemaps_dir)
        
        # Copy compressed sitemap
        FileUtils.cp(tmp_sitemap_path, public_sitemap_path)
        FileUtils.cp(tmp_sitemap_path, public_sitemaps_dir.join('sitemap.xml.gz'))
        
        # Generate uncompressed XML for direct access
        compressed_content = File.read(tmp_sitemap_path)
        uncompressed_content = Zlib::GzipReader.new(StringIO.new(compressed_content)).read
        File.write(Rails.root.join('public', 'sitemap.xml'), uncompressed_content)
        
        Rails.logger.info "Sitemap generated successfully using direct method"
      else
        Rails.logger.error "Generated sitemap file not found at #{tmp_sitemap_path}"
      end
    rescue => e
      Rails.logger.error "Failed to generate sitemap: #{e.message}"
      Rails.logger.error e.backtrace.join("\n")
    end
  end
end
