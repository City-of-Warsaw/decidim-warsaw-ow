# Decidim::Samladminauth

SAML-based admin authentication with MFA for Decidim.

This module provides SAML 2.0 Single Sign-On authentication for administrators through Azure AD / Microsoft Entra ID with Multi-Factor Authentication support.

## Features

- SAML 2.0 SSO authentication
- Azure AD / Entra ID integration
- Multi-Factor Authentication (MFA) support
- Group-based authorization
- Automatic user provisioning (admin accounts)
- Fallback to standard Decidim login

## Installation

Add this line to your application's Gemfile:

```ruby
gem "decidim-samladminauth", path: "./decidim-module-samladminauth"
gem "ruby-saml", "~> 1.16"
```

And then execute:

```bash
bundle install
```

## Configuration

### Environment Variables

```bash
# Identity Provider (Azure AD / Entra ID) configuration
SAML_IDP_SSO_URL=https://login.microsoftonline.com/<tenant-id>/adlogin2
SAML_IDP_SLO_URL=https://login.microsoftonline.com/<tenant-id>/adlogin2
SAML_IDP_ENTITY_ID=https://sts.windows.net/<tenant-id>/

# Service Provider (your app) configuration (optional - auto-detected)
SAML_BASE_URL=https://your-domain.com

# Certificate - path to file or certificate content
# Option 1: File path (place certificate at config/certs/azure_ad_saml.crt)
# Option 2: Direct certificate content
SAML_IDP_CERT="-----BEGIN CERTIFICATE-----\nMIIC8D...\n-----END CERTIFICATE-----"

# Authorization - Object ID of Azure AD group (empty = no group restriction)
SAML_REQUIRED_GROUP=a1b2c3d4-e5f6-7890-abcd-ef1234567890
```

### Azure AD Setup

See [docs/SAML_ADMIN_AUTH_POC.md](../../docs/SAML_ADMIN_AUTH_POC.md) for detailed Azure AD configuration.

## Usage

### Administrator Login

1. Navigate to `/adlogin`
2. Click "Sign in with Azure AD"
3. Authenticate with Azure AD (login + MFA)
4. You will be redirected back and logged in as administrator

### Standard Decidim Login (Fallback)

For emergency access or break-glass accounts, standard Decidim login remains available at `/users/sign_in`.

## License

This gem is licensed under the [GNU AGPL v3.0](LICENSE-AGPLv3.txt).
