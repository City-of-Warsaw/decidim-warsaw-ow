# frozen_string_literal: true

require "rails"
require "decidim/core"

module Decidim
  module Volunteering
    module Core
      class Engine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::Core

        routes do
          resources :sitemap, path: "mapa-strony", only: [:index]
        end

        initializer "decidim_volunteering_core.append_routes" do
          Rails.application.routes.append do
            extend Decidim::Routes::LocaleRedirects
            scope "/:locale", **locale_scope_options do
              mount Decidim::Volunteering::Core::Engine, at: "/"
            end
          end
        end

        initializer "decidim_volunteering_core.initialize_visual_sitemap", after: :load_config_initializers do
          Rails.application.config.visual_sitemap_configuration = [
            { label: -> { I18n.t("homepage", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim.root_path } },
            { label: -> { I18n.t("volunteering_offers", scope: "decidim.volunteering.sitemap.index.labels") }, items: [
              { label: -> { I18n.t("individual_offers", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim_volunteering_offers.individuals_offers_path } },
              { label: -> { I18n.t("group_offers", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim_volunteering_offers.groups_offers_path } },
              { label: -> { I18n.t("organizers", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim_volunteering_institutions.institutions_path } }]
            },
            { label: -> { I18n.t("news", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim_volunteering_news.news_index_path } },
            { label: -> { I18n.t("for_volunteer", scope: "decidim.volunteering.sitemap.index.labels") }, items: [
              { label: -> { I18n.t("volunteer_knowledge_base", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim_volunteering_knowledge_base.knowledge_base_volunteers_index_path } },
              { label: -> { I18n.t("volunteer_events", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim_volunteering_events.volunteer_events_path } }]
            },
            { label: -> { I18n.t("for_organizer", scope: "decidim.volunteering.sitemap.index.labels") }, items: [
              { label: -> { I18n.t("organizer_knowledge_base", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim_volunteering_knowledge_base.knowledge_base_organizers_index_path } },
              { label: -> { I18n.t("organizer_events", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim_volunteering_events.organizer_events_path } }]
            },
            { label: -> { I18n.t("about_us", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim.page_path("o-nas") } },
            { label: -> { I18n.t("contact", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim.page_path("kontakt") } },
            { label: -> { I18n.t("terms_of_service", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim.page_path("terms-of-service") } },
            { label: -> { I18n.t("privacy_policy", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim.page_path("polityka-prywatnosci") } },
            { label: -> { I18n.t("accessibility_declaration", scope: "decidim.volunteering.sitemap.index.labels") }, url: -> { decidim.page_path("deklaracja-dostepnosci") } },
          ]
        end
      end
    end
  end
end
