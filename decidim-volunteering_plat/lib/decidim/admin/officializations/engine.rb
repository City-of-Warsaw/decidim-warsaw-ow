# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Admin::Officializations
      end
    end
  end
end
