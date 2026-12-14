# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Volunteering
    module KnowledgeBase
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::KnowledgeBase

        routes do
          # scope "/baza-wiedzy", as: "knowledge_base" do
          #   get "/", to: "knowledge_base#index", as: :index
          #   get "/:general_category/:category/:slug", to: "knowledge_base#show", as: :item
          # end
          scope "/baza-wiedzy", as: "knowledge_base" do
            # General Index
            scope "/wolontariusze", as: "volunteers" do
              get "/", to: "knowledge_base#index", defaults: { context: "volunteers" }, as: :index
              get "/:general_category/:slug", to: "knowledge_base#show", defaults: { context: "volunteers" }, as: :item
              get "/faq/:slug", to: "knowledge_base#show", defaults: { context: "volunteers" }, as: :faq_v_item
            end

            # Organizatorzy Section
            scope "/organizatorzy", as: "organizers" do
              get "/", to: "knowledge_base#index", defaults: { context: "organizers" }, as: :index
              get "/:general_category/:slug", to: "knowledge_base#show", defaults: { context: "organizers" }, as: :item
              get "/faq/:slug", to: "knowledge_base#show", defaults: { context: "organizers" }, as: :faq_o_item
            end
          end
        end

        initializer "decidim_volunteering_knowledge_base.initialize_routes" do
          Rails.application.routes.append do
            extend Decidim::Routes::LocaleRedirects
            scope "/:locale", **locale_scope_options do
              mount Decidim::Volunteering::KnowledgeBase::Engine, at: "/"
            end
          end
        end
      end
    end
  end
end
