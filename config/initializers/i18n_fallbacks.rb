# frozen_string_literal: true

# Decidim resets config.i18n.fallbacks while the app boots, and the default
# locale is Polish. Apply both directions after initialization so a missing
# Polish string uses the English Decidim copy, and a missing English string
# still uses the Polish copy.
Rails.application.config.after_initialize do
  require "i18n/backend/fallbacks"
  I18n::Backend::Simple.include(I18n::Backend::Fallbacks) unless I18n.backend.class.ancestors.include?(I18n::Backend::Fallbacks)
  I18n.fallbacks = I18n::Locale::Fallbacks.new(en: [:pl], pl: [:en])
end
