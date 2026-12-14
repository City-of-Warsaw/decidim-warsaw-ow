# frozen_string_literal: true

$LOAD_PATH.push File.expand_path("lib", __dir__)

require "decidim/samladminauth/version"

Gem::Specification.new do |s|
  s.version = Decidim::Samladminauth::VERSION
  s.authors = ["Decidim Warsaw"]
  s.email = ["it@um.warszawa.pl"]
  s.license = "AGPL-3.0"
  s.homepage = "https://github.com/decidim/decidim-module-samladminauth"
  s.metadata = {
    "bug_tracker_uri" => "https://github.com/decidim/decidim/issues",
    "source_code_uri" => "https://github.com/decidim/decidim"
  }
  s.required_ruby_version = ">= 3.4.7"

  s.name = "decidim-samladminauth"
  s.summary = "SAML-based admin authentication with MFA for Decidim"
  s.description = "Provides SAML SSO authentication for administrators with Azure AD and MFA support"

  s.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").select do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?(*%w[app/ config/ db/ lib/ Rakefile README.md])
    end
  end

  s.add_dependency "decidim-core", Decidim::Samladminauth::DECIDIM_VERSION
  s.add_dependency "ruby-saml", "~> 1.16"

  s.add_development_dependency "decidim-dev", Decidim::Samladminauth::DECIDIM_VERSION
end
