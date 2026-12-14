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

## Entra ID (Azure AD) Setup

1. **Enterprise applications** -> **+ New application** -> **Create your own** -> non-gallery
2. **Single sign-on** -> **SAML** -> Basic SAML Configuration:
    - Identifier (Entity ID): `https://your-domain.pl/adlogin/metadata`
    - Reply URL (ACS): `https://your-domain.pl/adlogin/callback`
    - Sign on URL: `https://your-domain.pl/adlogin`
3. **Attributes & Claims**: default claims are sufficient (email, name, givenname, surname)
4. **SAML Signing Certificate** -> Download **Certificate (Base64)**
5. Copy URLs from **Set up [App Name]** and set them as environment variables:
    - Login URL -> `SAML_IDP_SSO_URL`
    - Azure AD Identifier -> `SAML_IDP_ENTITY_ID`
    - Logout URL -> `SAML_IDP_SLO_URL`
6. Use the downloaded Base64 certificate in one of two ways:
    - place the file at `config/certs/azure_ad_saml.crt` (option A), or
    - paste the content as a single line with `\n` as line breaks into `SAML_IDP_CERT` (option B)
7. **Users and groups**: assign users who should have admin access. Optionally create a security group (e.g. `decidim_ow_admin`) and assign it to the application.
   - To restrict login to group members only: enable group claims (step 3 -> **Add a group claim** -> Groups assigned to the application -> Source: **Group ID**), copy the group **Object ID** and set it as `SAML_REQUIRED_GROUP`. Requires **Entra ID Premium P1**.
   - Without Premium P1: access is controlled solely by assignment in this screen. Only assigned users and groups can log in.
   - In both cases, provide the group **Object ID** (`SAML_REQUIRED_GROUP`) so the application can map group membership to the admin role.
8. **Properties**: set **Assignment required = Yes** to block unassigned users

## Configuration

### Environment Variables

```bash
# Identity Provider (Entra ID) configuration, copied from "Set up [App Name]"
SAML_IDP_SSO_URL=https://login.microsoftonline.com/<tenant-id>/saml2
SAML_IDP_SLO_URL=https://login.microsoftonline.com/<tenant-id>/saml2
SAML_IDP_ENTITY_ID=https://sts.windows.net/<tenant-id>/

# Service Provider (this application) base URL (optional, auto-detected)
SAML_BASE_URL=https://your-domain.pl

# Certificate, one of:
# Option A: place the file at config/certs/azure_ad_saml.crt
# Option B: paste the content as a single line with \n
SAML_IDP_CERT="-----BEGIN CERTIFICATE-----\nMIIC8...\n-----END CERTIFICATE-----"

# Object ID of the Entra ID group (empty = no group restriction, Premium P1 required for group claims)
SAML_REQUIRED_GROUP=<group-object-id>

# Claim logging for troubleshooting (disable in production)
SAML_DEBUG=false
```

### SAML Claims

The application reads user attributes from the SAML assertion in the following order (first match wins):

| Field      | Claim URIs tried                                     |
|------------|------------------------------------------------------|
| email      | `NameID` -> `emailaddress` claim -> `email`          |
| first_name | `givenname` (full URI) -> `givenname` -> `firstName` |
| last_name  | `surname` (full URI) -> `surname` -> `lastName`      |
| groups     | `groups` (full URI) -> `groups`                      |

Default Entra ID claim URIs:

```
http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress
http://schemas.xmlsoap.org/ws/2005/05/identity/claims/givenname
http://schemas.xmlsoap.org/ws/2005/05/identity/claims/surname
http://schemas.microsoft.com/ws/2008/06/identity/claims/groups
```

External Entra tenants may send different claim names (e.g. `email`, `given_name`, `family_name`). With `SAML_DEBUG=true`
the application logs the received claims at `DEBUG` level on every login attempt:

```
SAML login attempt — nameid: "user@domain.pl"
SAML claims received: ["http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress", ...]
SAML resolved — email: "user@domain.pl", first_name: "Jan", last_name: "Kowalski", groups: []
```

If `first_name` or `last_name` is blank after login, check the logs to see which claim keys were received and add
support for them in `SamlAuthorizationService`.

### Login URLs

| URL                 | Purpose                                           |
|---------------------|---------------------------------------------------|
| `/adlogin`          | Admin login page                                  |
| `/adlogin/callback` | SAML assertion endpoint (set as ACS URL in Entra) |
| `/adlogin/metadata` | SP metadata (can be imported into Entra)          |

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
