# frozen_string_literal: true

require_relative "lib/decidim/forms/extended/version"

Gem::Specification.new do |spec|
  spec.name = "decidim-forms-extended"
  spec.version = Decidim::Forms::Extended::VERSION
  spec.authors = []
  spec.email = []
  spec.homepage = "https://github.com/xxxxx/decidim-forms-extended"
  spec.summary = "Adds Question types to Decidim::Forms."

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "decidim-core", Decidim::Forms::Extended.decidim_version
  spec.add_dependency "decidim-forms", Decidim::Forms::Extended.decidim_version
  spec.add_dependency "deface"

  spec.add_development_dependency "decidim", Decidim::Forms::Extended.decidim_version
  spec.add_development_dependency "decidim-admin", Decidim::Forms::Extended.decidim_version
  spec.add_development_dependency "decidim-dev", Decidim::Forms::Extended.decidim_version
end
