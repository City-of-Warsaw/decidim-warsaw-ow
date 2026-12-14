# frozen_string_literal: true

$LOAD_PATH.push File.expand_path("lib", __dir__)

require "decidim/volunteering_plat/version"

Gem::Specification.new do |s|
  s.version = Decidim::VolunteeringPlat.version
  s.authors = []
  s.email = []
  s.license = "AGPL-3.0"
  s.homepage = "https://github.com/xxxxx/decidim-module-volunteeringplat"
  s.required_ruby_version = ">= 3.4.7"

  s.name = "decidim-volunteering_plat"
  s.summary = "A decidim module that contains a volunteering platform"
  s.description = "Incorporates a volunteering platform into your Decidim application."

  s.files = Dir["{app,config,db,lib}/**/*", "LICENSE-AGPLv3.txt", "Rakefile", "README.md"]

  s.add_dependency "decidim-core", Decidim::VolunteeringPlat.decidim_version
  s.add_dependency "wicked_pdf", "~> 2.6"
  s.add_dependency "rubyzip", "~> 2.3"
  
  # wkhtmltopdf-binary is optional - prefer system installation
  # Only add as dependency if system wkhtmltopdf is not available
  unless File.exist?('/usr/bin/wkhtmltopdf')
    s.add_dependency "wkhtmltopdf-binary", "~> 0.12"
  end

  s.add_development_dependency "decidim", Decidim::VolunteeringPlat.decidim_version
  s.add_development_dependency "decidim-admin", Decidim::VolunteeringPlat.version
  s.add_development_dependency "decidim-dev", Decidim::VolunteeringPlat.decidim_version
  s.metadata["rubygems_mfa_required"] = "true"
end
