# SAML / Entra ID - Setup

## Entra ID (Azure AD)

1. **Enterprise applications** → **+ New application** → **Create your own** → non-gallery
2. **Single sign-on** → **SAML** → Basic SAML Configuration:
    - Identifier (Entity ID): `https://your-domain.pl/adlogin/metadata`
    - Reply URL (ACS): `https://your-domain.pl/adlogin/callback`
    - Sign on URL: `https://your-domain.pl/adlogin`
3. **Attributes & Claims** — default claims are sufficient (email, name, givenname, surname)
4. **SAML Signing Certificate** → Download **Certificate (Base64)**
5. Copy URLs from **Set up [App Name]** and set as environment variables:
    - Login URL → `SAML_IDP_SSO_URL`
    - Azure AD Identifier → `SAML_IDP_ENTITY_ID`
    - Logout URL → `SAML_IDP_SLO_URL`
6. Download Base64 certificate and either:
    - place file at `config/certs/azure_ad_saml.crt` (option A), or
    - paste content as single line with `\n` as line breaks into `SAML_IDP_CERT` (option B)
7. **Users and groups** → assign users who should have admin access. Optionally create a security group (e.g. `decidim_ow_admin`) and assign it to the application.
   - To restrict login to group members only: enable group claims (step 3 → **Add a group claim** → Groups assigned to the application → Source: **Group ID**), copy the group **Object ID** and set it as `SAML_REQUIRED_GROUP`. Requires **Entra ID Premium P1**.
   - Without Premium P1: access is controlled solely by assignment in this screen — only assigned users/groups can log in.
   - In both cases, provide the group **Object ID** (`SAML_REQUIRED_GROUP`) so the application can map group membership to the admin role.
8. **Properties** → set **Assignment required = Yes** to block unassigned users

## Application

### Environment variables

```bash
SAML_IDP_SSO_URL=https://login.microsoftonline.com/<tenant-id>/adlogin
SAML_IDP_SLO_URL=https://login.microsoftonline.com/<tenant-id>/adlogin
SAML_IDP_ENTITY_ID=https://sts.windows.net/<tenant-id>/
SAML_BASE_URL=https://OW-domain.sample
# Certificate — one of:
# Option A: place file at config/certs/azure_ad_saml.crt
# Option B: paste content as single line with \n
SAML_IDP_CERT="-----BEGIN CERTIFICATE-----\nMIIC8...\n-----END CERTIFICATE-----"
# Optional: Entra ID Premium P1 required for group filtering
SAML_REQUIRED_GROUP=<group-object-id>
# Enable claim logging for troubleshooting (disable in production)
SAML_DEBUG=false
```

### SAML claims

The application reads user attributes from the SAML assertion in the following order (first match wins):

| Field      | Claim URIs tried                                   |
|------------|----------------------------------------------------|
| email      | `NameID` → `emailaddress` claim → `email`          |
| first_name | `givenname` (full URI) → `givenname` → `firstName` |
| last_name  | `surname` (full URI) → `surname` → `lastName`      |
| groups     | `groups` (full URI) → `groups`                     |

Default Entra ID claim URIs:

```
https://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress
https://schemas.xmlsoap.org/ws/2005/05/identity/claims/givenname
https://schemas.xmlsoap.org/ws/2005/05/identity/claims/surname
https://schemas.microsoft.com/ws/2008/06/identity/claims/groups
```

External Entra tenants may send different claim names (e.g. `email`, `given_name`, `family_name`). On every login
attempt the application logs the received claims at `INFO` level:

```
SAML login attempt — nameid: "user@domain.pl"
SAML claims received: ["http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress", ...]
SAML resolved — email: "user@domain.pl", first_name: "Jan", last_name: "Kowalski", groups: []
```

If `first_name` or `last_name` is blank after login, check the logs to see which claim keys were actually received and
add support for them in `SamlAuthorizationService`.

To enable claim logging, set `SAML_DEBUG=true` in the environment. Logs appear at `DEBUG` level on every login attempt.
Disable in production (`SAML_DEBUG=false`).

### Login URLs

| URL                 | Purpose                                           |
|---------------------|---------------------------------------------------|
| `/adlogin`          | Admin login page                                  |
| `/adlogin/callback` | SAML assertion endpoint (set as ACS URL in Entra) |
| `/adlogin/metadata` | SP metadata (can be imported into Entra)          |
