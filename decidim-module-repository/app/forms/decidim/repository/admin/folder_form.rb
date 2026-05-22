# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class FolderForm < Decidim::Form

        attribute :title, String

        validates :title, presence: true
      end
    end
  end
end
