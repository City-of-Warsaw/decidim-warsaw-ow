# Decidim::VolunteeringPlat

Incorporates a volunteering platform into your Decidim application.

## Usage

Volunteering Platform will be available as a Space????.

## Installation

Add this line to your application's Gemfile:

```ruby
gem "decidim-volunteering_plat"
```

And then execute:

```bash
bundle install
bundle exec rails decidim_volunteering_plat:install:migrations
bundle exec rails db:migrate
```

### Run tests

Create a dummy app in your application (if not present):

```bash
bin/rails decidim:generate_external_test_app
cd spec/decidim_dummy_app/
bundle exec rails decidim_volunteering_plat:install:migrations
RAILS_ENV=test bundle exec rails db:migrate
sed -i -s 's/config.cache_classes = true/config.cache_classes = false/g' config/environments/test.rb
cd ../..
```

And run tests:

```bash
bundle exec rspec spec
```

## Contributing

See [Decidim](https://github.com/decidim/decidim).

## License

This engine is distributed under the GNU AFFERO GENERAL PUBLIC LICENSE.
