# frozen_string_literal: true

require "decidim/components/namer"
require "decidim/core/test/factories"

FactoryBot.define do
  factory :ldapadminauth_component, parent: :component do
    name { Decidim::Components::Namer.new(participatory_space.organization.available_locales, :ldapadminauth).i18n_name }
    manifest_name :ldapadminauth
    participatory_space { create(:participatory_process, :with_steps) }
  end

  # Add engine factories here
end
