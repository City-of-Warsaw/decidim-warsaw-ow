# frozen_string_literal: true

class AddReplyToEmailToDecidimBulletinEmailServers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_bulletin_email_servers, :reply_to_email, :string
  end
end
