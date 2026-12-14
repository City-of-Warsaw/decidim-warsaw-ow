# Interceptor that sets a global Reply-To header on all system emails.
# Configured via DECIDIM_MAILER_SENDER env variable (stored in Decidim.config.mailer_sender).
# Always overrides reply_to because Devise sets it to the same value as from by default.
# Bulletin mailers opt out by setting X-Bulletin-Mailer header and use their own per-server reply_to.
class MailReplyToInterceptor
  def self.delivering_email(message)
    if message["X-Bulletin-Mailer"].present?
      message["X-Bulletin-Mailer"] = nil
      return
    end

    reply_to = Decidim.config.mailer_sender
    return if reply_to.blank?

    # Always override reply_to - Devise sets it to the same value as from by default
    message.reply_to = [reply_to]
  end
end

ActionMailer::Base.register_interceptor(MailReplyToInterceptor)
