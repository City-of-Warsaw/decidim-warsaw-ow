# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/events/test/factories"
require "rspec/cells"

# WUM-2830: the hidden fields of the files already attached to a multiple upload (gallery, downloads) were named
# "event[photos]" without "[]". With two or more files the server got only the last one and the gallery cleanup
# removed the others on every save. Found by e2e cases TC-OFR-234 and TC-WYD-096.
RSpec.describe Decidim::UploadModalCell, type: :cell do
  controller Decidim::ApplicationController

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:partner) { create(:user, :confirmed, organization:) }
  let(:event) do
    create(:event, :email_registration, organization:, user: partner, event_start_date: 5.days.from_now, event_end_date: 5.days.from_now)
  end
  let!(:photos) { create_list(:attachment, 2, :with_image, attached_to: event) }
  let(:event_form) { Decidim::Volunteering::Events::Admin::EventForm.from_model(event).with_context(current_organization: organization) }
  let(:builder) { Decidim::FormBuilder.new(:event, event_form, controller.view_context, {}) }

  before do
    allow(controller).to receive(:current_organization).and_return(organization)
    # The test environment has no compiled assets; icons are not under test.
    allow(Shakapacker.manifest).to receive(:lookup!).and_return("/packs/test.svg")
  end

  def hidden_names(multiple:)
    html = cell("decidim/upload_modal", builder, attribute: :photos, resource_name: "event", resource_class: "Decidim::Attachment",
                                                  attachments: photos, multiple:, titled: multiple).call.to_s
    Nokogiri::HTML(html).css("input[type=hidden][id^='hidden_photos_']").map { |input| input["name"] }
  end

  it "sends every attached file of a multiple upload" do
    expect(hidden_names(multiple: true)).to eq(%w(event[photos][] event[photos][]))
  end

  it "keeps a single name for a single upload" do
    expect(hidden_names(multiple: false)).to all(eq("event[photos]"))
  end
end
