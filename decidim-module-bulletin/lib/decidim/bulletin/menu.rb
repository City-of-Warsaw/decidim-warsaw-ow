module Decidim
  module Bulletin
    class Menu
      def self.register_newsletter_menu!
        Decidim.menu :admin_bulletin_submenu do |menu|
          menu.add_item :campaigns,
                        I18n.t("campaigns", scope: "decidim.admin.bulletin.menu"),
                        decidim_admin_bulletin.campaigns_path,
                        position: 1,
                        active: is_active_link?(decidim_admin_bulletin.campaigns_path, :inclusive)
          menu.add_item :bulletin_lists,
                        I18n.t("lists", scope: "decidim.admin.bulletin.menu"),
                        decidim_admin_bulletin.bulletin_lists_path,
                        position: 2,
                        active: is_active_link?(decidim_admin_bulletin.bulletin_lists_path, :inclusive)
          menu.add_item :email_templates,
                        I18n.t("email_templates", scope: "decidim.admin.bulletin.menu"),
                        decidim_admin_bulletin.email_templates_path,
                        position: 3,
                        active: is_active_link?(decidim_admin_bulletin.email_templates_path, :inclusive)
          menu.add_item :bulletin_email_servers,
                        I18n.t("email_servers", scope: "decidim.admin.bulletin.menu"),
                        decidim_admin_bulletin.bulletin_email_servers_path,
                        position: 4,
                        active: is_active_link?(decidim_admin_bulletin.bulletin_email_servers_path, :inclusive)
        end
      end
    end
  end
end