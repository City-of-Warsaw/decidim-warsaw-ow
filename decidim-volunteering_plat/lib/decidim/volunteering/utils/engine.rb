# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Volunteering
    module Utils
      # This is the engine that runs on the public interface of Offers.
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Utils
      end
    end
  end
end
