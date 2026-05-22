# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class GenerateInstitutionVersionDiff < Decidim::Command
          def initialize(institution)
            @institution = institution
          end

          def call
            # Get the most recent version (previous state before last update)
            @previous_version = institution.versions.reorder(created_at: :desc).first
            
            if @previous_version
              # Compare current institution state with the previous version
              @diff = institution_version_diff(institution, @previous_version)
            else
              # No previous versions - first time, no changes to show
              @diff = {}
            end

            broadcast(:ok, diff: @diff, previous_version: @previous_version)
          end

          private

          attr_reader :institution

          include Decidim::Volunteering::Institutions::Admin::InstitutionVersionsHelper
        end
      end
    end
  end
end
