# frozen_string_literal: true

module Decidim
  module Volunteering
    module ContentBlocks
      class CouncilAccessibilityInfoCell < Decidim::ViewModel

        def scope
          "decidim.volunteering.content_blocks.council_accessibility_info"
        end

        def links
          links_list = []

          if accessibility_declaration_page.present?
            links_list << { title: translated_attribute(accessibility_declaration_page.title), href: decidim.page_path(accessibility_declaration_page),
                            icon: "a11y-declaration" }
          end

          links_list + [
            { title: t("blocks.buildings_accessibility", scope:),
              href: accessibility_building_url,
              external: accessibility_building_url_external.present?,
              icon: "a11y-building"
            },
            { title: t("blocks.pjm_translator", scope:),
              href: accessibility_pjm_url,
              external: accessibility_pjm_url_external.present?,
              icon: "a11y-pjm"
            },
            { title: t("blocks.report_accessibility_lack", scope:),
              href: accessibility_missing_url,
              external: accessibility_missing_url_external.present?,
              icon: "a11y-pencil"
            }
          ]
        end

        def accessibility_building_url
          model.settings.accessibility_building_url
        end

        def accessibility_building_url_external
          model.settings.accessibility_building_url_external
        end

        def accessibility_pjm_url
          model.settings.accessibility_pjm_url
        end

        def accessibility_pjm_url_external
          model.settings.accessibility_pjm_url_external
        end

        def accessibility_missing_url
          model.settings.accessibility_missing_url
        end

        def accessibility_missing_url_external
          model.settings.accessibility_missing_url_external
        end

        private

        def accessibility_declaration_page
          @accessibility_declaration_page ||= Decidim::StaticPage.find_by(slug: "deklaracja-dostepnosci")
        end
      end
    end
  end
end
