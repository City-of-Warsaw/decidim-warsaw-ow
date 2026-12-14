# decidim_warsaw_ow

Free Open-Source participatory democracy, citizen participation and open government for cities and organizations

This is the open-source repository for decidim_warsaw_ow, based on [Decidim](https://github.com/decidim/decidim).

## Application certificates configuration

[Certificates configuration README.md](config/certs/README.md)

## Preparing local environment

Create vars.sh file in local folder with variables for local development, for example:

```
# Export defined variables
set -a

# Local development variables
POSTGRES_IMAGE="postgres:17.10"
REDIS_IMAGE="redis:8.2.1"
MAILPIT_IMAGE="axllent/mailpit:v1.21.2"
APP_IMAGE="decidim-warsaw-ow-local:latest"

# AWS ECR connection variables
AWS_REGION="eu-west-1"
AWS_ACCOUNT_ID="<aws-account-id>"
# AWS_ACCESS_KEY_ID="XXX"
# AWS_SECRET_ACCESS_KEY="XXX"
# AWS_SESSION_TOKEN="XXX"
```

### Build all

Builds the Decidim container, starts PostgreSQL, starts Mailpit and starts the container in production mode. Still you
have to enter the container and create the database and seed it.

```
./local/all.sh
```

### Build step by step

1. Decidim container

  ```
  ./local/build-container.sh
  ```

2. Start PostgreSQL database

  ```
  ./local/postgres-up.sh
  ```

3. Start Redis

  ```
  ./local/redis-up.sh
  ```

4. Start Mailpit

  ```
  ./local/mailpit-up.sh
  ```

5. Run Decidim container

- In development mode

  ```
  ./local/dev-up.sh
  ```

- In production mode

  ```
  ./local/prod-up.sh
  ```

### Initialize Decidim database (on the first run)

Use the `RUN_DB_CREATE`, `RUN_DB_MIGRATE`, and `RUN_DB_SEED` environment variables in the Docker container, or run the
following commands.

Enter the Decidim application container

```
./local/app-connect.sh
```

Run script to create Decidim databases

```
bin/rails db:create
```

Run script to configure Decidim databases

```
bin/rails db:migrate
```

(Optionally) Fill Decidim with exemplary organizations - takes a while

```
bin/rails db:seed
```

Create admin user - enter the Decidim application container

```
./local/app-connect.sh
```

Start Rails Console

```
rails console
```

Run script to create admin user

```
Decidim::System::Admin.create!(
  email: "system@example.org",
  password: "<strong-password>",
  password_confirmation: "<strong-password>"
)
```

### Access Decidim application in development mode

Open the address in the browser

```
http://localhost:3000
```

### Access Decidim application in production mode

Add entries to the local hosts file `C:\Windows\System32\drivers\etc\hosts`

```
127.0.0.1 decidim-warsaw-ow.example.com
```

Open the address in the browser

```
https://decidim-warsaw-ow.example.com:3000
```

### Access Mailpit

Open the address in the browser

```
http://localhost:8025
```

### Admin Ldap Auth Local

Navigate to http://localhost:3000/adlogin

Use credentials for authentication to LDAP.
User must be in group CN=<value>,CN=<value>,DC=<value>,DC=<value>,DC=<value>.

login: <value>
password: <value>

## End-to-end regression tests

Playwright regression tests that drive the whole application through the browser live in `e2e/`. Setup, running, reports and cleanup are described (in Polish) in [e2e/README.md](e2e/README.md).

## Static code analysis with SonarQube

### Start SonarQube

```bash
docker compose -f docker-compose-sonarqube.yml up -d
```

SonarQube will be available at http://localhost:9001 (first start takes ~2 minutes).
Default credentials: `admin` / `admin` — you will be prompted to change the password on first login.

### Generate an access token

Go to http://localhost:9001/account/security and create a **User Token**.

### Run analysis

```bash
SONAR_TOKEN=<your-token> ./local/sonarqube-scan.sh
```

Results: http://localhost:9001/dashboard?id=decidim-warsaw-ow

Analysis covers all custom Decidim modules (`decidim-module-*`, `decidim-volunteering_plat`, etc.) and the main `app/` directory. Tests, migrations, and vendor code are excluded.

### Stop SonarQube

```bash
docker compose -f docker-compose-sonarqube.yml down
```

---

## Publishing image to AWS ECR manually

Build the container

```
./local/build-container.sh
```

Authenticate to ECR

```
./local/auth-to-ecr.sh
```

Set image tag for ECR

```
./local/tag-image-for-ecr.sh
```

Push image to ECR

```
./local/push-image-to-ecr.sh
```

## PDF Generation Requirements

The application includes a PDF generation feature for volunteer documents. This requires `wkhtmltopdf` to be installed.

### Local Development Setup

#### Ubuntu/Debian

```bash
sudo apt-get update
sudo apt-get install wkhtmltopdf
```

#### Ubuntu 24.04 LTS (recommended approach)

The system-installed version is preferred over the gem binary:

```bash
sudo apt-get update
sudo apt-get install wkhtmltopdf
```

#### Windows

Download the installer from [wkhtmltopdf.org](https://wkhtmltopdf.org/downloads.html) and add the installation directory
to your PATH.

#### macOS (Apple Silicon)

When `/usr/bin/wkhtmltopdf` is missing, Rails uses the binary from the `wkhtmltopdf-binary` gem
(`wkhtmltopdf_macos_cocoa`). That file is x86_64. On Apple Silicon, PDF generation fails with `Errno::EBADARCH`
(`Bad CPU type in executable`) unless Rosetta 2 is installed:

```bash
softwareupdate --install-rosetta --agree-to-license
```

Restart the Rails server after installing Rosetta. There is no official arm64 build of wkhtmltopdf for macOS, so a
Homebrew package does not replace this step.

#### Alternative: Gem-based Installation

If system installation is not available, the application will fall back to using the `wkhtmltopdf-binary` gem. However,
this may not work on all platforms (e.g., Ubuntu 24.04).

### Docker/Production Environment

The Dockerfile automatically installs the required dependencies:

- System `wkhtmltopdf` package
- Required libraries (`libxrender1`, `libfontconfig1`, etc.)
- Fallback handling for missing `libssl1.1`

### Verification

Test the installation:

```bash
wkhtmltopdf --version
```

### Troubleshooting

If you encounter PDF generation errors:

1. **Check wkhtmltopdf installation:**
   ```bash
   which wkhtmltopdf
   wkhtmltopdf --version
   ```

2. **Ubuntu specific issues:**
    - The `wkhtmltopdf-binary` gem doesn't support Ubuntu's latest versions (24.04+).
    - Use system package: `sudo apt-get install wkhtmltopdf`

3. **Missing libraries in Docker:**
    - The Dockerfile includes required dependencies
    - Rebuild the container if issues persist

4. **Permissions issues:**
    - Ensure the Rails application can execute wkhtmltopdf
    - Check file permissions and PATH

## Environment variables

### PDF Generation Configuration

The PDF generation can be configured through the Rails initializer (`config/initializers/wicked_pdf.rb`). By default,
the application:

1. **Prefers system wkhtmltopdf** (`/usr/bin/wkhtmltopdf`)
2. **Falls back to gem binary** if system version is unavailable
3. **Uses Xvfb in production** for headless rendering
4. **Logs configuration** on startup for debugging

### LDAP configuration

| Name                | Description                                 | Example Value                                       |
|---------------------|---------------------------------------------|-----------------------------------------------------|
| `AD_USE_TLS`        | Enable TLS connection to AD server          | `false`                                             |
| `AD_DEBUG`          | Enable debug mode for AD operations         | `true`                                              |
| `AD_HOSTS`          | Comma-separated list of AD server hostnames/IPs (min. 2 recommended) | `dc01.example.local,dc02.example.local` |
| `AD_HOST`           | Active Directory server hostname/IP (fallback if AD_HOSTS not set)   | `0.0.0.0`                           |
| `AD_PORT`           | Active Directory server port                | `389`                                               |
| `AD_USER`           | Distinguished Name (DN) of the AD bind user | `CN=Administrator,CN=Users,DC=example,DC=local`    |
| `AD_PASSWORD`       | Password for AD bind user                   | `xxxx`                                              |
| `AD_BASE_DN`        | Base Distinguished Name for AD searches     | `CN=Users,DC=example,DC=local`                     |
| `AD_REQUIRED_GROUP` | Required AD group for user access           | `CN=<admin_group>,CN=Users,DC=example,DC=local` |
| `AD_ATTR_LOGIN`     | AD attribute for user login/username        | `sAMAccountName`                                    |
| `AD_ATTR_FIRSTNAME` | AD attribute for user's first name          | `givenName`                                         |
| `AD_ATTR_LASTNAME`  | AD attribute for user's last name           | `sn`                                                |
| `AD_ATTR_MAIL`      | AD attribute for user's email address       | `mail`                                              |
| `AD_ATTR_GROUP`     | AD attribute for user's group membership    | `memberOf`                                          |
| `AD_CB_FAILURE_THRESHOLD` | Failures before circuit opens for a host | `3`                                           |
| `AD_CB_RECOVERY_TIMEOUT`  | Seconds a host stays excluded after circuit opens | `30`                                  |

### Matomo configuration

| Name                  | Description                                                                               | Example Value            |
|-----------------------|-------------------------------------------------------------------------------------------|--------------------------|
| MATOMO_SITE_ID        | The unique site identifier in Matomo.                                                     | `1`                      |
| MATOMO_HOST_URL       | The base URL of Matomo instance. Used to send tracking data to the correct Matomo server. | `http://locahost/matomo` |
| MATOMO_TAG_MANAGER_ID | The unique site container identifier (e.g., 5xWp6v2L) in Matomo.                          | `http://locahost/matomo` |

### Multi-Factor Authentication (MFA) configuration

| Name                   | Description                                      | Default Value | Example Value |
|------------------------|--------------------------------------------------|---------------|---------------|
| `MFA_CODE_VALIDITY`    | MFA code validity period in seconds             | `300` (5 min) | `600`         |
| `MFA_MAX_ATTEMPTS`     | Maximum failed MFA attempts before lockout      | `3`           | `5`           |
| `MFA_LOCKOUT_DURATION` | Lockout duration in seconds after max attempts  | `900` (15 min)| `1800`        |
| `MFA_CODE_LENGTH`      | Length of MFA verification code (digits)        | `6`           | `8`           |
| `MFA_RESEND_COOLDOWN`  | Cooldown between resend requests in seconds     | `60` (1 min)  | `120`         |

### Redis configuration
Application uses Redis for session storage, Action Cable and caching (Sidekiq + Rack::Attack).

| Redis Database ID | Description                       | 
|-------------------|-----------------------------------|
| `0`               | Sidekiq + Rack::Attack caching    |
| `1`               | Action Cable                      |
| `2`               | Session storage                   |
---

## Documentation

### Admin Authentication

- **[SAML Admin Authentication POC](docs/SAML_ADMIN_AUTH_POC.md)** - Complete guide for migrating admin authentication from LDAP to SAML with MFA
- **[SAML Deployment Checklist](docs/SAML_DEPLOYMENT_CHECKLIST.md)** - Quick reference checklist for deployment day
- **[SAML Admin User Guide](docs/SAML_ADMIN_USER_GUIDE.md)** - End-user instructions for admins on how to login with Azure AD + MFA

### Other Documentation

- [Application Certificates Configuration](config/certs/README.md)
- [Component Initialization](README-component-init.md)
- [Repository Initialization](README-repo-init.md)
