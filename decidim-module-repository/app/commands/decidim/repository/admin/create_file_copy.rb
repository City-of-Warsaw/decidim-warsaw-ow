# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class CreateFileCopy < CreateFile

        def initialize(form, file)
          @form = form
          @file = file
        end
      end
    end
  end
end
