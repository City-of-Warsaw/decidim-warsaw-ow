Rails.application.config.to_prepare do
  # Include the user decorator only once
  unless Decidim::User.included_modules.include?(Decidim::UserDecorator)
    Decidim::User.include(Decidim::UserDecorator) if defined?(Decidim::UserDecorator)
  end
  
  # Unsubscribe any existing subscriber to avoid duplicates
  if Rails.application.instance_variable_defined?(:@bulletin_user_update_subscriber)
    ActiveSupport::Notifications.unsubscribe(Rails.application.instance_variable_get(:@bulletin_user_update_subscriber))
  end
  
  # Subscribe to user update events and store subscriber reference
  subscriber = ActiveSupport::Notifications.subscribe("decidim.user.updated") do |name, start, finish, id, payload|
    # Extract user and changes from payload
    user = payload[:user]
    changes = payload[:changes]

    # Call your handler service
    Decidim::Bulletin::UserUpdateEventHandler.new(user, changes).process
  rescue => e
    Rails.logger.error "Bulletin user update handler error: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
  end
  
  # Store subscriber reference to prevent duplicates on reload
  Rails.application.instance_variable_set(:@bulletin_user_update_subscriber, subscriber)
end