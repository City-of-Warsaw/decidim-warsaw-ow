# frozen_string_literal: true

Deface::Override.new(virtual_path: "decidim/forms/admin/questionnaires/_form",
                     name: "extend_decidim_forms_js",
                     insert_top: ".form__wrapper",
                     text: "<%= append_javascript_pack_tag 'decidim_forms_extended_admin' %>"
                     )
