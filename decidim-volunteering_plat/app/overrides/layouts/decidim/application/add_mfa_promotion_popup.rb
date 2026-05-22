# frozen_string_literal: true

Deface::Override.new(
  virtual_path: "layouts/decidim/application",
  name: "add_mfa_promotion_popup",
  insert_before: "erb[loud]:contains('yield')",
  text: "<%= render 'decidim/shared/multi_factor_promotion_popup' if user_signed_in? %>"
)
