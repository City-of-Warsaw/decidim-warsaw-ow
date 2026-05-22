def create_system_email_server(organization)
  return unless Decidim::Bulletin::EmailServer.find_by(name: "System", organization: organization).nil?
  from_name = begin
                Decidim.config.mailer_sender.split("<").first.strip
              rescue StandardError
                "Decidim"
              end
  from_email = begin
                 Decidim.config.mailer_sender.match(/<(.+)>/).try(:[], 1) || Decidim.config.mailer_sender
               rescue StandardError
                 "no-reply@example.org"
               end
  Decidim::Bulletin::EmailServer.create!(
    name: "System",
    server: ENV.fetch("SMTP_HOST", nil),
    port: ENV["SMTP_PORT"].to_i,
    domain: ENV.fetch("SMTP_DOMAIN", nil),
    authentication: "plain",
    username: ENV.fetch("SMTP_USERNAME", nil),
    password: ENV.fetch("SMTP_PASSWORD", nil),
    secure: false, # Mailpit typically doesn't use secure connection in development
    use_start_tls: false, # Mailpit typically doesn't use STARTTLS in development
    from_name:,
    from_email:,
    organization: organization
  )
end

def add_default_subscription_lists(organization)
  system_email_server = Decidim::Bulletin::EmailServer.find_by(name: "System", organization: organization)

  # Create the volunteer list
  if Decidim::Bulletin::List.exists?(name: "Lista Wolontariuszy", organization: organization)
    Rails.logger.info "'Lista Wolontariuszy' bulletin list already exists"
  else
    Decidim::Bulletin::List.create!(
      name: "Lista Wolontariuszy",
      description: { pl: "Chcę otrzymywać wiadomości dedykowane dla wolontariuszy", en: "I want to receive messages dedicated to volunteers" },
      is_system: true,
      visible_to_roles: %w(vplat_volunteer admin),
      email_server_id: system_email_server.id,
      organization: organization
    )
    Rails.logger.info "Created 'Lista Wolontariuszy' bulletin list"
  end

  # Create the organization coordinator list
  if Decidim::Bulletin::List.exists?(name: "Lista Koordynatorów Organizacji", organization: organization)
    Rails.logger.info "'Lista Koordynatorów Organizacji' bulletin list already exists"
  else
    Decidim::Bulletin::List.create!(
      name: "Lista Koordynatorów Organizacji",
      description: { pl: "Chcę otrzymywać wiadomości dedykowane dla koordynatorów organizacji", en: "I want to receive messages dedicated to organization coordinators" },
      is_system: true,
      visible_to_roles: %w(vplat_organizer admin),
      email_server_id: system_email_server.id,
      organization: organization
    )
    Rails.logger.info "Created 'Lista Koordynatorów Organizacji' bulletin list"
  end

  # Create the public subscription list
  if Decidim::Bulletin::List.exists?(name: "Lista Subskrypcji z Widgetu", organization: organization)
    Rails.logger.info "'Lista Subskrypcji z Widgetu' bulletin list already exists"
  else
    Decidim::Bulletin::List.create!(
      name: "Lista Subskrypcji z Widgetu",
      description: { pl: "Publiczna lista subskrypcji dostępna dla wszystkich użytkowników", en: "Public subscription list available to all users" },
      is_system: false,
      visible_to_roles: ["anonymous_user"],
      email_server_id: system_email_server.id,
      organization: organization
    )
    Rails.logger.info "Created 'Lista Subskrypcji Publicznych' bulletin list"
  end

  # Create the partners list
  if Decidim::Bulletin::List.exists?(name: "Lista Partnerów", organization: organization)
    Rails.logger.info "'Lista Partnerów' bulletin list already exists"
  else
    Decidim::Bulletin::List.create!(
      name: "Lista Partnerów",
      description: { pl: "Chcę otrzymywać wiadomości dedykowane dla partnerów", en: "I want to receive messages dedicated to partners" },
      is_system: true,
      visible_to_roles: %w(vplat_partner admin),
      email_server_id: system_email_server.id,
      organization: organization
    )
    Rails.logger.info "Created 'Lista Partnerów' bulletin list"
  end
end

def add_bulletin_subscription_content_block_to_homepage(organization)
  return if Decidim::ContentBlock.where(decidim_organization_id: organization.id, scope_name: :homepage, manifest_name: :bulletin_subscription).exists?
  # Find the highest weight for homepage content blocks
  last_weight = Decidim::ContentBlock.where(decidim_organization_id: organization.id, scope_name: :homepage)
                                     .order("weight DESC")
                                     .limit(1)
                                     .pluck(:weight)
                                     .first || 0
  # Add the bulletin subscription content block at the end
  content_block = Decidim::ContentBlock.create!(
    decidim_organization_id: organization.id,
    weight: last_weight + 10, # Add at the end
    scope_name: :homepage,
    manifest_name: :bulletin_subscription,
    published_at: Time.current
  )

  list = Decidim::Bulletin::List.find_by(name: "Lista Subskrypcji z Widgetu", organization: organization)

  if list
    # Configure the content block with this list and default texts
    settings = content_block.settings || {}
    settings["bulletin_list_id"] = list.id
    settings["title_pl"] = "Nie przegap żadnej inicjatywy!"
    settings["title_en"] = "Don't miss any initiative!"
    settings["subtitle_pl"] = "Zapisz się do newslettera i bądź na bieżąco z wydarzeniami wolontariackimi w Warszawie. Otrzymuj informacje o nowych projektach, szkoleniach i możliwościach pomocy."
    settings["subtitle_en"] = "Subscribe to the newsletter and stay up to date with volunteering events in Warsaw. Receive information about new projects, training and opportunities to help."
    settings["button_text_pl"] = "Zasubskrybuj"
    settings["button_text_end"] = "Subscribe"

    content_block.settings = settings
    content_block.save!

    puts "Configured bulletin_subscription content block with list: #{list.name} (id: #{list.id})"
  else
    puts "Warning: Could not find 'Lista Subskrypcji z Widgetu' bulletin list"
  end
end

Decidim::Organization.find_each do |organization|
  create_system_email_server(organization)
  add_default_subscription_lists(organization)
  add_bulletin_subscription_content_block_to_homepage(organization)
end