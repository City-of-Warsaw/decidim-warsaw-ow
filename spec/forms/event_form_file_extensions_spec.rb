# frozen_string_literal: true

require "rails_helper"

# WUM-2854: the organization's allowed formats are split by type: images for the gallery, the rest for the attachments,
# so files no longer move between the two sections.
RSpec.describe Decidim::Volunteering::Events::Admin::EventForm do
  let(:form) { described_class.new }

  def blob(name)
    ActiveStorage::Blob.create_and_upload!(io: StringIO.new("x"), filename: name)
  end

  def extension_errors(**files)
    files.each { |field, value| form.public_send(:"#{field}=", value) }
    form.validate_file_extensions
    form.errors.to_hash.slice(:add_photos, :add_documents)
  end

  it "splits the organization formats into images and other files" do
    settings = Decidim.organization_settings(nil)

    expect(described_class.gallery_extensions(nil)).to eq(settings.upload_allowed_file_extensions_image)
    expect(described_class.attachment_extensions(nil)).to include("pdf")
    expect(described_class.attachment_extensions(nil)).not_to include("jpg", "png", "webp")
  end

  it "accepts images in the gallery and other allowed files in the attachments" do
    expect(extension_errors(add_photos: [{ file: blob("a.JPG").signed_id }, { file: blob("b.webp").signed_id }],
                            add_documents: [{ file: blob("c.pdf").signed_id }, { file: blob("d.txt").signed_id }])).to be_empty
  end

  it "rejects a non-image file in the gallery" do
    expect(extension_errors(add_photos: [{ file: blob("a.pdf").signed_id }])).to have_key(:add_photos)
  end

  it "rejects an image in the attachments" do
    expect(extension_errors(add_documents: [{ file: blob("a.png").signed_id }])).to have_key(:add_documents)
  end

  it "applies the same split to the offer form" do
    offer_form = Decidim::Volunteering::Offers::Admin::OfferForm.new(add_photos: [{ file: blob("a.pdf").signed_id }],
                                                                    add_documents: [{ file: blob("b.png").signed_id }])
    offer_form.validate_file_extensions

    expect(offer_form.errors.to_hash).to include(:add_photos, :add_documents)
  end

  it "keeps files already attached, so existing events with other formats can be saved" do
    legacy = blob("stary.png")
    # Mark the blob as already attached, as for a file kept from an earlier save.
    ActiveStorage::Attachment.insert!({ name: "file", record_type: "Decidim::Attachment", record_id: 0, blob_id: legacy.id, created_at: Time.current })

    expect(extension_errors(add_documents: [{ file: legacy.signed_id }])).to be_empty
  end
end
