# frozen_string_literal: true

module Decidim
  module Volunteering
    module KnowledgeBase
      class Menu
        def self.register_knowledge_base_menu!
          Decidim.menu :admin_knowledge_base_menu do |menu|
            menu.add_item :active_knowledge_base,
                          I18n.t("active_knowledge_base", scope: "decidim.admin.knowledge.knowledge_base_submenu"),
                          decidim_cms_navigations_admin.knowledge_index_path,
                          position: 1,
                          icon_name: "information-line",
                          active: is_active_link?(decidim_cms_navigations_admin.knowledge_index_path, :exclusive)
            menu.add_item :archived_knowledge_base,
                          I18n.t("archived_knowledge_base", scope: "decidim.admin.knowledge.knowledge_base_submenu"),
                          decidim_cms_navigations_admin.archived_knowledge_index_path,
                          position: 2,
                          icon_name: "information-line",
                          active: is_active_link?(decidim_cms_navigations_admin.archived_knowledge_index_path, :exclusive)
            menu.add_item :archived_knowledge_base,
                          I18n.t("deleted_knowledge_base", scope: "decidim.admin.knowledge.knowledge_base_submenu"),
                          decidim_cms_navigations_admin.manage_trash_knowledge_index_path,
                          position: 3,
                          icon_name: "delete-bin-line",
                          active: is_active_link?(decidim_cms_navigations_admin.manage_trash_knowledge_index_path, :exclusive)
          end
        end
      end
    end
  end
end
