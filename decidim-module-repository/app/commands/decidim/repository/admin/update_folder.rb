# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class UpdateFolder < Decidim::Commands::UpdateResource

        fetch_form_attributes :title
      end
    end
  end
end
