# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class UpdateMenu < Command
        attr_reader :form, :menu, :user

        def initialize(form, menu, user)
          @form = form
          @menu = menu
          @user = user
        end

        def call
          return broadcast(:invalid) if form.invalid?

          transaction do
            update_menu!
            update_menu_items!
          end
          broadcast(:ok, menu)
        end

        private

        def update_menu!
          Decidim.traceability.update!(menu, user, menu_attributes)
        end

        def update_menu_items!
          @form.menu_items.each do |form_menu_item|
            update_menu_item_model(form_menu_item)
          end
        end

        def update_menu_item_model(form_menu_item)
          attributes = menu_item_attributes(form_menu_item)
          record = Decidim::Cms::Navigations::MenuItem.find_by(id: form_menu_item.id) || @menu.menu_items.build(attributes)

          if record.persisted?
            if form_menu_item.deleted?
              record.destroy!
            else
              record.update!(attributes)
            end
          else
            record.save!
            update_parent_id_form_attributes(record, form_menu_item.decidim_menu_item_temp_id)
          end
        end

        def destroy_menu_items
          menu.menu_items.destroy_all
        end

        def menu_attributes
          {
            title: form.title
          }
        end

        def menu_item_attributes(form_menu_item)
          {
            title: form_menu_item.title,
            url: form_menu_item.url,
            position: form_menu_item.position,
            external_link: form_menu_item.external_link,
            created_at: form_menu_item.created_at,
            decidim_menu_id: form_menu_item.decidim_menu_id,
            decidim_menu_item_parent_id: form_menu_item.decidim_menu_item_parent_id
          }
        end

        def update_parent_id_form_attributes(menu_item_record, form_menu_item_temp_id)
          @form.menu_items.each do |form_menu_item|
            next if form_menu_item.decidim_menu_item_parent_id != form_menu_item_temp_id

            form_menu_item.decidim_menu_item_parent_id = menu_item_record.id
          end
        end
      end
    end
  end
end
