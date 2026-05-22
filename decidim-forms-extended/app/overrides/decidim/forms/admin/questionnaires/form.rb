# frozen_string_literal: true

Deface::Override.new(virtual_path: "decidim/forms/admin/questionnaires/_form",
                     name: "extend_decidim_forms_js",
                     insert_after: "erb[loud]:contains('append_javascript_pack_tag')",
                     text: "
                       <%= append_javascript_pack_tag 'decidim_forms_extended_admin' %>
                     ",
                     :original => '877d2cc5440ebe59e6bed23e8570e3e978d9f499' 
                     )
