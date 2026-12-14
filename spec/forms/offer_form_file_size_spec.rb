# frozen_string_literal: true

require "rails_helper"

# WUM-2853: the 5 MB limit for offer files was checked only in the upload dialog.
RSpec.describe Decidim::Volunteering::Offers::Admin::OfferForm do
  let(:limit) { Decidim::Volunteering::Offer::FILE_UPLOAD_SIZE_LIMIT }
  let(:form) { described_class.new }

  def blob(bytes, name = "plik.pdf")
    ActiveStorage::Blob.create_and_upload!(io: StringIO.new("0" * bytes), filename: name, content_type: "application/pdf")
  end

  def size_errors(**files)
    files.each { |field, value| form.public_send(:"#{field}=", value) }
    form.new_files_within_size_limit
    form.errors.to_hash.slice(:add_documents, :add_photos)
  end

  it "accepts a new document within the limit" do
    expect(size_errors(add_documents: [{ file: blob(limit).signed_id, title: "ok" }])).to be_empty
  end

  it "rejects a new document over the limit" do
    expect(size_errors(add_documents: [{ file: blob(limit + 1).signed_id, title: "duzy" }])).to have_key(:add_documents)
  end

  it "rejects a new photo over the limit" do
    expect(size_errors(add_photos: [{ file: blob(limit + 1, "foto.png").signed_id, title: "duze" }])).to have_key(:add_photos)
  end

  it "skips a file that is already attached, so legacy files do not block editing" do
    legacy = blob(limit + 1)
    # Mark the blob as already attached, as for a file kept from an earlier save.
    ActiveStorage::Attachment.insert!({ name: "file", record_type: "Decidim::Attachment", record_id: 0, blob_id: legacy.id, created_at: Time.current })

    expect(size_errors(add_documents: [{ file: legacy.signed_id, title: "stary" }])).to be_empty
  end
end
