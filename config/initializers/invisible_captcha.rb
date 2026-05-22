# frozen_string_literal: true

# Invisible Captcha Configuration
# https://github.com/markets/invisible_captcha
#
# This gem provides spam protection using honeypot fields and timestamp-based rate limiting
InvisibleCaptcha.setup do |config|
  # Honeypot field name (default: 'subtitle')
  # This hidden field will trap bots that auto-fill forms
  config.honeypots = %w[email subtitle website]

  # Visual honeypots are hidden with CSS instead of inline styles
  # This makes it harder for bots to detect the honeypot
  config.visual_honeypots = false

  # Time-based rate limiting (timestamp check)
  # Minimum time in seconds between page load and form submission
  # Bots typically submit forms instantly, humans need time to fill them
  # Default: 4 seconds
  config.timestamp_threshold = 4 # seconds

  # IMPORTANT: Disable timestamp globally
  # It causes routing errors when trying to redirect on spam detection
  # Use honeypot-only protection instead
  config.timestamp_enabled = false

  # Inject honeypot automatically in forms
  # When true, honeypot fields are added automatically to all forms
  # When false, you must manually add <%= invisible_captcha %> to forms
  config.injectable_styles = false

  # Custom error message for timestamp violations
  # This message is shown when form is submitted too quickly
  # config.timestamp_error_message = "Form submitted too quickly. Please try again."

  # Sentence for spam detection log
  # config.sentence_for_humans = "If you are human, ignore this field"
end
