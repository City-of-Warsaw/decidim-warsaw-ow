# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"

module Decidim::Volunteering::Users
  RSpec.describe UnconfirmedUsersCleanupJob do
    let(:organization) { create(:organization) }

    def create_volunteer(confirmed_at:, created_at: 2.days.ago, admin: false, invitation_accepted_at: nil, **additional)
      user = create(:user, organization:, confirmed_at:, created_at:, admin:, invitation_accepted_at:,
                           roles: [Decidim::VolunteeringPlat.role(:volunteer)])
      Decidim::Volunteering::Accounts::UserAdditionalData.create!(
        { user:, organization:, first_name: "Jan", last_name: "Kowalski", is_adult: true }.merge(additional)
      )
      user
    end

    def minor_attributes(sent_at:, consent_given_at: nil)
      {
        is_adult: false,
        guardian_consent_email: "guardian@example.org",
        guardian_consent_confirmation_token: consent_given_at ? nil : "token",
        guardian_consent_confirmation_sent: sent_at,
        guardian_consent_confirmation_date: consent_given_at
      }
    end

    def run_job
      described_class.perform_now
    end

    describe "own email confirmation" do
      it "deletes an account not confirmed within 24 hours" do
        user = create_volunteer(confirmed_at: nil, created_at: 25.hours.ago)

        expect { run_job }.to change { Decidim::User.exists?(user.id) }.from(true).to(false)
      end

      it "keeps an account registered less than 24 hours ago" do
        user = create_volunteer(confirmed_at: nil, created_at: 23.hours.ago)

        run_job

        expect(Decidim::User.exists?(user.id)).to be(true)
      end

      it "keeps a confirmed adult volunteer" do
        user = create_volunteer(confirmed_at: 2.days.ago)

        run_job

        expect(Decidim::User.exists?(user.id)).to be(true)
      end
    end

    describe "guardian consent for minor volunteers" do
      it "deletes the account and its additional data when the guardian did not consent within 24 hours, even if the volunteer confirmed the email" do
        user = create_volunteer(confirmed_at: 2.days.ago, **minor_attributes(sent_at: 25.hours.ago))

        run_job

        expect(Decidim::User.exists?(user.id)).to be(false)
        expect(Decidim::Volunteering::Accounts::UserAdditionalData.exists?(decidim_user_id: user.id)).to be(false)
      end

      it "deletes the account when neither the volunteer nor the guardian confirmed" do
        user = create_volunteer(confirmed_at: nil, created_at: 25.hours.ago, **minor_attributes(sent_at: 25.hours.ago))

        run_job

        expect(Decidim::User.exists?(user.id)).to be(false)
      end

      it "keeps the account within 24 hours of submitting the registration form" do
        user = create_volunteer(confirmed_at: 1.hour.ago, created_at: 2.hours.ago, **minor_attributes(sent_at: 2.hours.ago))

        run_job

        expect(Decidim::User.exists?(user.id)).to be(true)
      end

      it "does not extend the period when the consent request was resent" do
        user = create_volunteer(confirmed_at: 2.days.ago, created_at: 25.hours.ago, **minor_attributes(sent_at: 1.hour.ago))

        run_job

        expect(Decidim::User.exists?(user.id)).to be(false)
      end

      it "counts the period from invitation acceptance for invited volunteers" do
        recently_accepted = create_volunteer(confirmed_at: 2.hours.ago, created_at: 10.days.ago, invitation_accepted_at: 2.hours.ago,
                                             **minor_attributes(sent_at: 2.hours.ago))
        accepted_long_ago = create_volunteer(confirmed_at: 25.hours.ago, created_at: 10.days.ago, invitation_accepted_at: 25.hours.ago,
                                             **minor_attributes(sent_at: 25.hours.ago))

        run_job

        expect(Decidim::User.exists?(recently_accepted.id)).to be(true)
        expect(Decidim::User.exists?(accepted_long_ago.id)).to be(false)
      end

      it "keeps the account when the guardian gave consent" do
        user = create_volunteer(confirmed_at: 2.days.ago, **minor_attributes(sent_at: 2.days.ago, consent_given_at: 1.day.ago))

        run_job

        expect(Decidim::User.exists?(user.id)).to be(true)
      end

      it "keeps the account when the volunteer has become an adult" do
        user = create_volunteer(confirmed_at: 2.days.ago, **minor_attributes(sent_at: 2.days.ago), is_adult: true)

        run_job

        expect(Decidim::User.exists?(user.id)).to be(true)
      end

      it "keeps the account when the consent request was never sent (guardian email set by an administrator)" do
        user = create_volunteer(confirmed_at: 2.days.ago, **minor_attributes(sent_at: nil))

        run_job

        expect(Decidim::User.exists?(user.id)).to be(true)
      end

      it "keeps migrated accounts" do
        user = create_volunteer(confirmed_at: 2.days.ago, migrated: true, **minor_attributes(sent_at: 2.days.ago))

        run_job

        expect(Decidim::User.exists?(user.id)).to be(true)
      end

      it "keeps admin accounts" do
        user = create_volunteer(confirmed_at: 2.days.ago, admin: true, **minor_attributes(sent_at: 2.days.ago))

        run_job

        expect(Decidim::User.exists?(user.id)).to be(true)
      end
    end

    describe "race condition protection" do
      it "skips a user whose guardian consented after the user was selected for deletion" do
        user = create_volunteer(confirmed_at: 2.days.ago, **minor_attributes(sent_at: 25.hours.ago))
        user.reload.additional_data.update!(guardian_consent_confirmation_date: Time.current)
        job = described_class.new
        allow(job).to receive(:find_expired_unconfirmed_users).and_return(Decidim::User.where(id: user.id))

        job.perform

        expect(Decidim::User.exists?(user.id)).to be(true)
      end
    end
  end
end
