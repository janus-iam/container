# Janus Docker image

Builds the base Janus Keycloak Docker image that is used in our cluster.

```bash
podman pull ghcr.io/janus-iam/container/janus-keycloak
```

## Build

The image downloads the `janus-theme-<version>.jar` release asset from [`janus-iam/keycloak-theme`](https://github.com/janus-iam/keycloak-theme) at the version pinned by `KEYCLOAK_THEME_VERSION` in the `Containerfile`, and copies it to `/opt/keycloak/providers/janus-theme.jar` before `kc.sh build`. Keycloak then registers the theme as `janus`.

```bash
podman build -f Containerfile -t janus-keycloak .
```

Bundling the theme does not select it. Each realm still needs Login, Account, Admin Console, and Email set to `janus` (Admin Console is set on the `master` realm).

## Extensions

This distribution contains the following extensions:

| Component              | Status             | Repository                                              | Description                                                              |
| ---------------------- | ------------------ | ------------------------------------------------------- | ------------------------------------------------------------------------ |
| TOTP Admin API         | 🚫 | https://github.com/janus-iam/keycloak-totp-admin-api    | Exposes TOTP lifecycle endpoints in the Keycloak Admin REST API.         |
| Kete                   | :white_check_mark: | https://github.com/FortuneN/kete                        | Streams matched Keycloak events to various destinations and formats.     |
| Janus theme            | :white_check_mark: | https://github.com/janus-iam/keycloak-theme             | Native Keycloak theme `janus` (login, account, admin, email, welcome).   |
| ALTCHA                 | :white_check_mark: | https://git.lacontrevoie.fr/lacontrevoie/keycloak-altcha | Self-hosted proof-of-work captcha for the registration flow.             |

Bundling ALTCHA does not enable it. Each realm needs a registration flow containing the **ALTCHA** step, and the login theme must render the widget in `login/register.ftl`. The `janus` theme does not include the widget as of 0.1.0. See the [upstream instructions](https://git.lacontrevoie.fr/lacontrevoie/keycloak-altcha).

## Disabled features

The image disables the following Keycloak features via `KC_FEATURES_DISABLED`. The variable is part of the image environment, so a container start keeps these features disabled:

| Feature                   | Description                                                                                          |
| ------------------------- | ---------------------------------------------------------------------------------------------------- |
| `organization`            | Multi-tenancy support for organizing users, groups, and clients into hierarchical organizational units. |
| `workflows`               | User-facing approval workflows for actions such as registration, password reset, and role requests.  |
| `impersonation`           | Admin or user impersonation, allowing one identity to act as another.                                |
| `authorization`           | OAuth 2.0 authorization services (RPT-based policies, scopes, and fine-grained client protection).   |
| `scripts`                 | Server-side JavaScript execution for custom logic (e.g., user storage providers, SPIs).              |
| `admin-fine-grained-authz` | Fine-grained admin console permissions via the admin authorization services.                        |
| `identity-brokering-api`  | OAuth 2.0 / OpenID Connect provider discovery and setup APIs.                                        |
| `twitter-broker`          | Twitter as a social identity provider (brokering) option.                                            |
| `kerberos`                | Kerberos / SSO integration for browser-based single sign-on.                                         |
| `jwt-authorization-grant` | JWT-as-authorization-grant flow for client credential exchange.                                       |
| `scim-api`                | SCIM 2.0 REST API for user and group provisioning.                                                   |
| `ciba`                    | Client Initiated Backchannel Authentication (CIBA) — asynchronous device-to-server auth.             |
| `step-up-authentication-saml` | Step-up authentication enforcement for SAML assertions.                                           |
| `user-event-metrics`      | Metrics collection and analytics for user lifecycle events.                                          |
| `log-mdc`                 | Logging MDC (Mapped Diagnostic Context) integration for contextual log lines.                        |
