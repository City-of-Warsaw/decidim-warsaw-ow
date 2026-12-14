# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

# WUM-2837: team members are stored with the application only (decidim_user_id stays empty), but the status change and the
# resignation looked the memberships up by the user, so a volunteer moved back to "Oczekujący" or resigning stayed in
# the task team. Found by e2e case TC-MOD-032.
RSpec.describe Decidim::Volunteering::Offers::Admin::UpdateIndividualApplicationStatus do
  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:institution) { create(:institution, :confirmed, organization:) }
  let(:offer) { create(:offer, organization:, institution:, status: :active, recipients: ["individuals"]) }
  let(:coordinator) { create(:user, :confirmed, organization:) }

  def accepted_application
    volunteer = create(:user, :confirmed, organization:, roles: ["vplat_volunteer"])
    Decidim::Volunteering::Offers::OfferApplication.create!(
      offer:, user: volunteer, application_type: "individual", application_status: "accepted", first_name: "Anna", last_name: "Testowa"
    )
  end

  let(:application) { accepted_application }
  let(:other_application) { accepted_application }
  # WithdrawOfferApplication reads current_user from its caller, as in UserApplicationsController.
  let(:current_user) { application.user }
  let(:team) { Decidim::Volunteering::Offers::OfferTaskTeam.create!(name: "Zespół", offer:) }

  before do
    # rubocop:disable RSpec/AnyInstance -- no geocoding in tests
    allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    # rubocop:enable RSpec/AnyInstance
    # The same way as CreateOfferTaskTeam stores members: the application only.
    [application, other_application].each do |member|
      Decidim::Volunteering::Offers::OfferTaskTeamMember.create!(offer_task_team: team, decidim_volunteering_offer_application_id: member.id)
    end
  end

  it "removes the volunteer from the task team when the status goes back to awaiting" do
    described_class.call(application, "awaiting", coordinator)

    expect(application.reload.task_teams).to be_empty
  end

  it "keeps the team and its other members" do
    described_class.call(application, "awaiting", coordinator)

    expect(other_application.reload.task_teams).to contain_exactly(team)
  end

  it "keeps the membership when the volunteer stays accepted" do
    described_class.call(application, "accepted", coordinator)

    expect(application.reload.task_teams).to contain_exactly(team)
  end

  it "removes the volunteer from the task team on resignation" do
    Decidim::Volunteering::Offers::WithdrawOfferApplication.call(application) { on(:ok) { nil } }

    expect(application.reload.task_teams).to be_empty
  end
end
