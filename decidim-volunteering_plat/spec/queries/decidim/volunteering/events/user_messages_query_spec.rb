# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Events
  describe UserMessagesQuery do
    subject(:results) { query.received_messages }

    let(:organization) { create(:organization, available_locales: [:en, :pl]) }
    let(:partner) { create(:user, :confirmed, organization: organization) }
    let(:current_user) { create(:user, :confirmed, organization: organization) }
    let(:event) do
      create(:event,
             organization: organization,
             user: partner,
             title: { en: "Active Event", pl: "Aktywne wydarzenie" })
    end
    let!(:event_application) do
      Decidim::Volunteering::Events::EventApplication.create!(
        user: current_user,
        event: event,
        first_name: "Jan",
        last_name: "Nowak",
        email: current_user.email
      )
    end
    let(:sender) { create(:user, :confirmed, organization: organization, name: "Partner User") }
    let(:other_volunteer) { create(:user, :confirmed, organization: organization, name: "Anna Nowak") }
    let!(:sender_additional_data) do
      Decidim::Volunteering::Accounts::UserAdditionalData.create!(
        user: sender,
        organization: organization,
        first_name: "Łukasz",
        last_name: "Kowalski"
      )
    end
    let(:filters) { {} }
    let(:query) do
      described_class.new(
        current_user: current_user,
        current_organization: organization,
        filters: filters
      )
    end

    def create_received_message(title:, content:, message_sender: sender)
      message = Decidim::Volunteering::Messaging::Message.create!(
        sender: message_sender,
        organization: organization,
        title: title,
        content: content,
        scope: "event",
        scope_id: event.id,
        allow_reply: true,
        send_email_notification: false
      )
      message.add_recipients(current_user)
      message
    end

    def create_sent_message(title:, content:, recipients: [])
      message = Decidim::Volunteering::Messaging::Message.create!(
        sender: current_user,
        organization: organization,
        title: title,
        content: content,
        scope: "event",
        scope_id: event.id,
        allow_reply: true,
        send_email_notification: false
      )
      message.add_recipients(recipients) if recipients.any?
      message
    end

    describe "#received_messages" do
      let!(:matching_title_message) { create_received_message(title: "Ważne ogłoszenie", content: "Treść wiadomości", message_sender: other_volunteer) }
      let!(:matching_content_message) { create_received_message(title: "Inny temat", content: "To jest ważna informacja", message_sender: other_volunteer) }
      let!(:matching_sender_message) { create_received_message(title: "Bez dopasowania", content: "Standardowa treść", message_sender: sender) }
      let!(:unrelated_message) do
        other_recipient = create(:user, :confirmed, organization: organization)
        message = Decidim::Volunteering::Messaging::Message.create!(
          sender: sender,
          organization: organization,
          title: "Ważne ogłoszenie",
          content: "Treść wiadomości",
          scope: "event",
          scope_id: event.id,
          allow_reply: true,
          send_email_notification: false
        )
        message.add_recipients(other_recipient)
        message
      end

      it "returns all received messages without a search filter" do
        expect(results).to contain_exactly(
          matching_title_message,
          matching_content_message,
          matching_sender_message
        )
      end

      context "when searching by title" do
        let(:filters) { { search: "wazne" } }

        it "matches regardless of case and Polish diacritics" do
          expect(results).to contain_exactly(matching_title_message)
        end
      end

      context "when searching by content" do
        let(:filters) { { search: "WAZNA" } }

        it "matches content case-insensitively" do
          expect(results).to contain_exactly(matching_content_message)
        end
      end

      context "when searching by sender name" do
        let(:filters) { { search: "lukasz" } }

        it "matches sender first name without Polish diacritics" do
          expect(results).to contain_exactly(matching_sender_message)
        end
      end

      context "when search term does not match any message" do
        let(:filters) { { search: "nieistniejacy-termin" } }

        it "returns no results" do
          expect(results).to be_empty
        end
      end
    end

    describe "#sent_messages" do
      subject(:sent_results) { query.sent_messages }

      let!(:matching_sent_message) do
        create_sent_message(title: "Ważne ogłoszenie wysłane", content: "Treść wiadomości")
      end
      let!(:matching_content_message) do
        create_sent_message(title: "Inny temat", content: "To jest ważna informacja")
      end
      let!(:matching_recipient_message) do
        create_sent_message(title: "Bez dopasowania", content: "Standardowa treść", recipients: [sender])
      end

      it "returns all sent messages without a search filter" do
        expect(sent_results).to contain_exactly(
          matching_sent_message,
          matching_content_message,
          matching_recipient_message
        )
      end

      context "when searching by title" do
        let(:filters) { { search: "wazne" } }

        it "matches regardless of case and Polish diacritics" do
          expect(sent_results).to contain_exactly(matching_sent_message)
        end
      end

      context "when searching by content" do
        let(:filters) { { search: "WAZNA" } }

        it "matches content case-insensitively" do
          expect(sent_results).to contain_exactly(matching_content_message)
        end
      end

      context "when searching by recipient name" do
        let(:filters) { { search: "lukasz" } }

        it "matches individual recipient first name without Polish diacritics" do
          expect(sent_results).to contain_exactly(matching_recipient_message)
        end
      end
    end
  end
end
