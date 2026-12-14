# frozen_string_literal: true

require "rails_helper"

# WUM-2823: values entered by Partners and coordinators (titles, address, leading person) must be shown as text.
# Decidim cells do not escape `<%= %>` output, so an event title such as `<img src=x onerror=alert(1)>` ran as a
# script on the event page and in the portal search (e2e case TC-WYD-022, which checks the rendered pages).
# Rendering these cells needs engine routes and compiled assets that the test environment lacks, so this spec checks
# the templates instead: every value printed from a translated attribute or from a user-entered field goes through
# decidim_html_escape. In cells neither link_to nor content_tag escapes its text, so their text is checked too, also in
# the Ruby files of the cells.
module CellTemplateEscaping
  TEMPLATES = Rails.root.glob("decidim-volunteering_plat/app/cells/**/*.erb").map(&:to_s)
  # Administrator content that is rich text by design.
  ALLOWED = %w(announcement_bar/show.erb).freeze
  SAFE_PREFIXES = ["decidim_html_escape", "decidim_sanitize", "t(", "render", "icon", "ow_icon", "cell("].freeze
  # link_to and content_tag print their first text argument as it is in cells.
  TAG_HELPER = /\A(link_to|content_tag)\s*\(?\s*(?:[:"'\w]+\s*,\s*)?/
  RUBY_FILES = Rails.root.glob("decidim-volunteering_plat/app/cells/**/*_cell.rb").map(&:to_s)
  USER_FIELDS = /\.(title|lead|name|display_name|leading_person|place_name|city|address_city|address_postal_code|full_street_name|engagement_time_guidelines)\b/
  # Cell methods that return user-entered text.
  USER_METHODS = /\A(benefit|label\(|formatted_street|institution_address)\b/

  def self.checked_templates
    TEMPLATES.reject { |path| ALLOWED.any? { |name| path.end_with?(name) } }
  end

  def self.unescaped_output(path)
    File.readlines(path).each_with_index.flat_map do |line, index|
      line.scan(/<%=(.*?)%>/).flatten.filter_map do |code|
        code = code.strip
        "line #{index + 1}: #{code}" if unescaped?(code)
      end
    end
  end

  # A content_tag or link_to call in the Ruby code of a cell that prints a translated attribute as it is.
  def self.unescaped_ruby(path)
    File.readlines(path).each_with_index.filter_map do |line, index|
      code = line.strip
      next unless code.match?(/\b(content_tag|link_to)\b/)

      "line #{index + 1}: #{code}" if code.match?(/(content_tag|link_to)\s*\(?[^,]*,?\s*translated_attribute\(/) && !code.include?("decidim_html_escape")
    end
  end

  def self.unescaped?(code)
    text = code.sub(TAG_HELPER, "")
    return false if text.start_with?(*SAFE_PREFIXES) || text.match?(/\A[\w.]*(_path|_url)\b/)

    text.start_with?("translated_attribute(") || text.match?(USER_FIELDS) || text.match?(USER_METHODS) || text.match?(/\.description\b/)
  end
end

RSpec.describe CellTemplateEscaping do
  it "finds the cell templates" do
    expect(CellTemplateEscaping::TEMPLATES).not_to be_empty
  end

  CellTemplateEscaping.checked_templates.each do |path|
    it "escapes user content in #{path.delete_prefix(Rails.root.to_s)}" do
      expect(CellTemplateEscaping.unescaped_output(path)).to eq([])
    end
  end

  CellTemplateEscaping::RUBY_FILES.each do |path|
    it "escapes user content in #{path.delete_prefix(Rails.root.to_s)}" do
      expect(CellTemplateEscaping.unescaped_ruby(path)).to eq([])
    end
  end
end
