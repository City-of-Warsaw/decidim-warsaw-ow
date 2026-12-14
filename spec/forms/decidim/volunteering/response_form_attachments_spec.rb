# frozen_string_literal: true

require "rails_helper"

# Decidim 0.32 upload validation assigns the blob through #add_attachments=, and
# MultipleAttachmentsMethods reads #add_attachments when saving a "files" answer.
RSpec.describe "Application response forms used by MultipleAttachmentsMethods" do
  [Decidim::Volunteering::Offers::ResponseForm, Decidim::Volunteering::Events::ResponseForm].each do |form_class|
    it "#{form_class} accepts uploaded files as add_attachments" do
      upload = [{ title: "Plik", file: "upload" }]
      form = form_class.new

      expect(form_class.attribute_names).to include("add_attachments")
      expect(form).to respond_to(:add_attachments=)

      form.add_attachments = upload

      expect(form.add_attachments).to eq(upload)
    end
  end
end
