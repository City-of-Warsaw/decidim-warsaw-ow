# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class RemoveFiles < Decidim::Command

        def initialize(ids, user)
          @ids = ids
          @user = user
        end

        def call

          broadcast(:invalid) if @ids.empty?

          destroy_files!

          broadcast(:ok)
        end

        private

        def destroy_files!
          files.each do |file|
            Decidim.traceability.perform_action!(:delete, file, @user) do
              file.destroy!
            end
          end
        end

        def files
          @files ||= Decidim::Repository::File.where(id: @ids)
        end
      end
    end
  end
end
