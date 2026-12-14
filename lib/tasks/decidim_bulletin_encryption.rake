# frozen_string_literal: true

namespace :decidim_bulletin do
  namespace :upgrade do
    desc "Re-encrypt bulletin SMTP passwords with the current AttributeEncryptor"
    task encryption: :environment do
      Decidim::Bulletin::EmailServer.find_each do |server|
        plain_password = server.password
        next if plain_password.blank?

        server.password = plain_password
        server.save!
      end
    end
  end
end

# Gem tasks load before files in lib/tasks, so the Decidim task already exists.
# The block runs after Decidim switches AttributeEncryptor to SHA256.
if Rake::Task.task_defined?("decidim:upgrade:encryption")
  Rake::Task["decidim:upgrade:encryption"].enhance do
    Rake::Task["decidim_bulletin:upgrade:encryption"].invoke
  end
else
  warn "decidim:upgrade:encryption is not defined; bulletin SMTP re-encryption was not attached"
end
