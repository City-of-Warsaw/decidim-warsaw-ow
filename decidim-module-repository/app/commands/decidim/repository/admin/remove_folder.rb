# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class RemoveFolder < Decidim::Command

        def initialize(folder, user)
          @folder = folder
          @user = user
        end

        def call
          transaction do
            destroy_files! if @folder.files.any?
            destroy_folder!
          end
          broadcast(:ok)
        end

        private

        def destroy_folder!
          Decidim.traceability.perform_action!(:delete, @folder, @user) do
            @folder.destroy!
          end
        end

        def destroy_files!
          @folder.files.each do |file|
            Decidim.traceability.perform_action!(:delete, file, @user) do
              file.destroy!
            end
          end
        end
      end
    end
  end
end
