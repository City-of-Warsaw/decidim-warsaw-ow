# frozen_string_literal: true

require "spec_helper"

module Decidim::Bulletin
  describe BulletinListSubscriptionService do
    subject { described_class.new }

    let(:admin_user) { create(:user, :admin) }
    let(:regular_user) { create(:user) }
    let(:volunteer_user) { create(:user) }
    
    let!(:list_for_all) { create(:bulletin_list, visible_to_roles: []) }
    let!(:list_for_anonymous) { create(:bulletin_list, visible_to_roles: ["anonymous_user"]) }
    let!(:list_for_admin) { create(:bulletin_list, visible_to_roles: ["admin"]) }
    let!(:list_for_volunteer) { create(:bulletin_list, visible_to_roles: ["vplat_volunteer"]) }
    
    before do
      # Stub volunteering_plat_role method for volunteer_user
      allow(volunteer_user).to receive(:respond_to?).with(:volunteering_plat_role).and_return(true)
      allow(volunteer_user).to receive(:volunteering_plat_role).and_return("volunteer")
      
      # Create a subscription for the regular user
      create(:bulletin_list_subscription, bulletin_list: list_for_all, user: regular_user)
    end
    
    describe "#lists_available_for_user" do
      context "when user is nil (anonymous)" do
        it "returns lists available for anonymous users" do
          result = subject.lists_available_for_user(nil)
          
          expect(result.length).to eq(2)
          expect(result.map { |r| r["id"] }).to include(list_for_all.id, list_for_anonymous.id)
        end
      end
      
      context "when user is an admin" do
        it "returns lists available for admin users" do
          result = subject.lists_available_for_user(admin_user)
          
          expect(result.length).to eq(2)
          expect(result.map { |r| r["id"] }).to include(list_for_all.id, list_for_admin.id)
        end
      end
      
      context "when user has volunteering platform role" do
        it "returns lists available for volunteer users" do
          result = subject.lists_available_for_user(volunteer_user)
          
          expect(result.length).to eq(2)
          expect(result.map { |r| r["id"] }).to include(list_for_all.id, list_for_volunteer.id)
        end
      end
      
      context "when user is a regular user" do
        it "returns only lists available for regular users with subscription status" do
          result = subject.lists_available_for_user(regular_user)
          
          expect(result.length).to eq(1)
          expect(result.map { |r| r["id"] }).to include(list_for_all.id)
          expect(result.find { |r| r["id"] == list_for_all.id }["subscribed"]).to be true
        end
      end
    end
  end
end
