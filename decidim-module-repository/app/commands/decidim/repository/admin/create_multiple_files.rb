# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class CreateMultipleFiles < Decidim::Command

        attr_reader :form

        def initialize(form, user)
          @form = form
          @user = user
        end

        def call
          return broadcast(:invalid) unless @form.valid? && process_files?

          build_files

          return broadcast(:invalid) if files_invalid?

          transaction do
            create_files
            broadcast(:ok)
          end
        end

        private

        def process_files?
          @form.add_files.any?
        end

        def build_files
          @files = []
          @form.add_files.compact_blank.each do |file|
            @files << Decidim::Repository::File.new(
              title: file[:title].presence || filename_for(file),
              user: @user,
              organization: form.current_organization,
              file: file[:file],
              decidim_repository_folder_id: form.decidim_repository_folder_id
            )
          end
        end

        def files_invalid?
          @files.each do |file|
            next if file.valid? || !file.errors.has_key?(:file)

            file.errors[:file].each do |error|
              @form.errors.add(:add_file, error)
            end

            return true
          end

          false
        end

        def create_files
          @files.each do |file|
            Decidim.traceability.perform_action!(:create, file, @user) do
              file.save!
            end
          end
        end

        def filename_for(attachment)
          return attachment.filename if attachment.instance_of?(ActionDispatch::Http::UploadedFile)

          blob(signed_id_for(attachment)).filename
        end

        def signed_id_for(attachment)
          return attachment[:file] if attachment.is_a?(Hash)

          attachment
        end

        def blob(signed_id)
          ActiveStorage::Blob.find_signed(signed_id)
        end
      end
    end
  end
end
