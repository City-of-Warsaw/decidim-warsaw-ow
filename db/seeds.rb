# frozen_string_literal: true

# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: "Star Wars" }, { name: "Lord of the Rings" }])
#   Character.create(name: "Luke", movie: movies.first)
# You can remove the 'faker' gem if you do not want Decidim seeds.
load Rails.root.join("decidim-module-bulletin", "db", "seeds.rb")
load Rails.root.join("decidim-volunteering_plat", "db", "seeds", "languages_seeds.rb")
load Rails.root.join("decidim-volunteering_plat", "db", "seeds", "language_proficiency_levels_seeds.rb")
