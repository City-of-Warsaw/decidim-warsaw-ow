# frozen_string_literal: true

require 'fileutils'
require 'zlib'
require 'stringio'

class GenerateSitemapJob < ApplicationJob
  queue_as :default

  def perform
    Rails.logger.info "Starting sitemap generation"
    
    begin
      generate_sitemap
      Rails.logger.info "Sitemap generation completed successfully"
    rescue => e
      Rails.logger.error "Sitemap generation failed: #{e.message}"
      Rails.logger.error e.backtrace.join("\n")
      raise e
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
      SitemapGenerator::Sitemap.verbose = true  # More verbose for scheduled jobs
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
        Rails.logger.info "Files created: #{public_sitemap_path}, #{public_sitemaps_dir.join('sitemap.xml.gz')}, #{Rails.root.join('public', 'sitemap.xml')}"
      else
        Rails.logger.error "Generated sitemap file not found at #{tmp_sitemap_path}"
      end
    rescue => e
      Rails.logger.error "Failed to generate sitemap: #{e.message}"
      Rails.logger.error e.backtrace.join("\n")
      raise e
    end
  end
end
