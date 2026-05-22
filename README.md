# Decidim OW – Volunteering Platform

The project's main objective is to launch a new digital service for the City of Warsaw: an online platform integrated with selected urban digital solutions to support the city's volunteering ecosystem.

Decidim OW is a platform that facilitates coordination between volunteers and organizations. Citizens can register as volunteers, browse and apply for volunteering offers and events, manage their activity, and engage with institutions through a dedicated digital service.

This is the open-source repository for **decidim-warsaw-ow**, built on [Decidim](https://github.com/decidim/decidim).

## Modules

The software is based on the **Decidim 0.29.1** solution — a system that includes ready-made modules. During development, additional modules were produced extending the functionality of existing modules or adding entirely new capabilities. All modules are an integral part of the platform, stored in this repository and installed together as one application.

### Stock modules

| # | Module | Gem name |
|---|--------|----------|
| 1 | Participatory processes | decidim-participatory_processes |
| 2 | Assemblies | decidim-assemblies |

### Custom and extended modules

| # | Module | Gem name | Description |
|---|--------|----------|-------------|
| 1 | Bulletin | decidim-bulletin | Newsletter and mailing list management. Allows administrators to manage subscription lists and send targeted bulletins to registered users and anonymous subscribers. |
| 2 | Forms Extended | decidim-forms-extended | Extends the core Decidim forms engine with additional field types and validation capabilities used across the volunteering registration flow. |
| 3 | LDAP Admin Auth | decidim-ldapadminauth | Active Directory integration adding the ability to authenticate internal (City of Warsaw) administrators via LDAP, with session and group-based access control. |
| 4 | Redirects | decidim-redirects | Adds URL redirect management to the admin panel, allowing administrators to define permanent or temporary redirects when content is moved or restructured. |
| 5 | Repository | decidim-repository | Media and file management module for administrators. Enables centralized storage and sharing of documents, catalogs, and attachments linked to offers or organizations. |
| 6 | REST API | decidim-rest_api | Adds a REST API layer enabling integration with external city systems and third-party services, with token-based authentication and rate limiting. |
| 7 | Volunteering Platform | decidim-volunteering_plat | The core volunteering module. Covers volunteer registration and profiles, institution management, volunteering offers and events, task teams, work cards, messaging, document generation, knowledge base, and multi-factor authentication. |

## License

The application is based on the [GNU Affero General Public License v3](LICENSE-AGPLv3.txt).

The City of Warsaw does not guarantee the proper functioning of the shared source code and does not provide any support for it.

## Installation

```bash
git clone https://github.com/City-of-Warsaw/decidim-warsaw-ow.git
cd decidim-warsaw-ow
bundle install
```

## Configuration

All secrets and environment-specific configuration must be provided via environment variables. Copy the required variables from `config/secrets.yml` and set them in your environment (e.g. via `.env` file, Kubernetes secrets, or a secrets manager).

Key variables:

| Variable | Description |
|----------|-------------|
| `SECRET_KEY_BASE` | Rails secret key base |
| `DATABASE_URL` | PostgreSQL connection URL |
| `REDIS_URL` | Redis connection URL |
| `REDIS_PASSWORD` | Redis authentication password |
| `SMTP_HOST` / `SMTP_PORT` / `SMTP_USERNAME` / `SMTP_PASSWORD` | Mail server settings |
| `AD_HOST` / `AD_USER` / `AD_PASSWORD` | Active Directory / LDAP credentials |
| `GUS_API_CLIENT_KEY` | GUS BIR1 API client key |

## Setting up the application

1. Create a system admin user:
   ```bash
   rails decidim_system:create_admin
   ```
2. Visit `<your app url>/system` and log in with your system admin credentials.
3. Create a new organization. Select the locales you want to use and set the default locale.
4. Set the correct default host for the organization.
5. Fill in the rest of the form and submit.
6. Use `/letter_opener` (development only) to confirm the admin user account and log in.

See the official [Decidim Getting Started guide](https://docs.decidim.org/en/install/) for full installation instructions.
