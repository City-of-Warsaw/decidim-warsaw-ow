# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module MenuItem
      extend ActiveSupport::Concern
      included do
        def initialize(label, url, identifier, options = {})
          @label = label
          @url = url
          @identifier = identifier
          @position = options[:position] || Float::INFINITY
          @if = options[:if]
          @active = options[:active]
          @icon_name = options[:icon_name]
          @ow_icon_name = options[:ow_icon_name]
          @submenu = options[:submenu]
        end

        attr_accessor :position
        attr_reader :label, :url, :active, :icon_name, :ow_icon_name, :submenu, :identifier

        def visible?
          return true if @if.nil? || @if

          false
        end
      end
    end
  end
end
