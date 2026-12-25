# Appwrite Taskboard (full-stack Dart)

A task board built on Appwrite with a completely Dart stack:

- **Appwrite** provides the backend services: Auth, TablesDB, and Storage.
- **Routed on `server_native`** is the trusted server: it verifies Appwrite
  JWTs and exposes `GET /api/me` (health at `GET /health`).
- **Jaspr** is the web frontend.
- **Flutter** is the mobile frontend, sharing the models, config, and auth
  contracts in `packages/shared` with the web shell.
- **Pulumi Dart + `pulumi_appwrite`** provisions the Appwrite project and
  its resources (auth methods, platform, bucket, database, table, columns).

This first slice delivers the scaffold and the sign-in flow end to end:
sign in with email/password against Appwrite, mint a JWT, and have the
server verify it.

```
┌─────────────────────────────┐      ┌──────────────────────────────┐
│ web/ (Jaspr, browser)       │      │ mobile/ (Flutter)            │
│ shared AuthGateway (REST)   │      │ shared AuthGateway (SDK)     │
└──────────────┬──────────────┘      └──────────────┬───────────────┘
               │ email/password session + JWT       │
               └──────────────┬─────────────────────┘
                              ▼
                    ┌───────────────────┐        ┌──────────────────┐
                    │ Appwrite          │◄──JWT──│ server/ (Routed) │
                    │ Auth/TablesDB/    │ verify │ /health, /api/me │
                    │ Storage           │        └──────────────────┘
                    └───────────────────┘
                              ▲
                    ┌───────────────────┐
                    │ infra/ (Pulumi)   │  provisions everything above
                    └───────────────────┘
```

## Layout

| Path               | Package                     | Role                                                                 |
| ------------------ | --------------------------- | -------------------------------------------------------------------- |
| `packages/shared`  | `appwrite_taskboard_shared` | Pure-Dart models, config, `AuthGateway` contract, `TaskboardApi`   |
| `server`           | `appwrite_taskboard_server` | Routed API on dart:io or `server_native`; JWT verification          |
| `web`              | `appwrite_taskboard_web`    | Jaspr app (server mode, single-page routing) with the login form   |
| `mobile`           | `appwrite_taskboard_mobile` | Flutter app with the same login flow                               |
| `infra`            | `appwrite_taskboard_infra`  | Pulumi stack provisioning the Appwrite project and resources       |

`packages/shared` and `server` form a pub workspace at this directory's
root. `infra` stands alone (its Pulumi `analyzer` pin conflicts with
Routed's under workspace unification), as do `web` and `mobile` (own
toolchains).

## Auth flow

1. The shell signs in directly against Appwrite
   (`POST /account/sessions`) via the shared `AuthGateway` contract.
2. It mints a short-lived JWT (`POST /account/jwts`).
3. It calls the server's `GET /api/me` with `Authorization: Bearer <jwt>`.
4. The server resolves the JWT against Appwrite (`GET /account` with the
   JWT header) and returns the user profile, or 401.

The Appwrite API key never reaches clients — only the endpoint, project
ID, and the short-lived session JWT cross the wire. SDK split: the server
and web shells use `dart_appwrite` (pure Dart — compiles on the VM and
into Jaspr's JS bundle), while the Flutter shell uses the `appwrite`
Flutter package.

## Prerequisites

- FVM with stable Dart (`fvm use stable` or add `~/fvm/versions/stable/bin`
  to PATH) and Flutter (`fvm use` for the pinned Flutter).
- Jaspr CLI for web: `dart pub global activate jaspr_cli`.
- Pulumi CLI with the Dart language host and `pulumi_appwrite` plugin
  (downloaded automatically via the schema's `pluginDownloadURL`) for
  `infra/`.

## Run

Provision the Appwrite project in two phases (organization key first,
then a project key — see `infra/lib/stack.dart` for why):

```bash
cd infra
pulumi stack init dev
pulumi config set appwrite:organizationId <organization-id>
pulumi config set --secret appwrite:organizationApiKey <org-api-key>
pulumi config set --secret appwrite:apiKey <org-api-key>   # same key, phase 1
pulumi up   # creates the project + mints nothing else yet

# Create a project API key for the new project in the Appwrite Console
# (project settings → API Keys), then switch the default provider to it:
pulumi config set --secret appwrite:apiKey <project-api-key>
pulumi config set taskboard:includeProjectResources true
pulumi up   # creates auth methods, platform, bucket, database, table, columns
```

Verified against a live `appwrite-taskboard` project (region `fra`):
all resources created, preview is a stable no-diff, and the server
verifies JWTs from the new project end to end.

Start the server:

```bash
cd server
export APPWRITE_PROJECT_ID=<project-id>
export SERVER_NATIVE=1   # optional: Rust transport via server_native
dart run bin/server.dart # listens on http://127.0.0.1:8080
```

Start the web frontend (development server):

```bash
cd web
jaspr serve --dart-define=APPWRITE_PROJECT_ID=<project-id>
# open http://localhost:8080
```

Start mobile:

```bash
cd mobile
flutter run --dart-define=APPWRITE_PROJECT_ID=<project-id>
# Android emulator: add --dart-define=TASKBOARD_SERVER_URL=http://10.0.2.2:8080
```

## Test

```bash
cd packages/shared && dart test
cd server && dart test            # server_testing + routed_testing + assertable_json
cd ../mobile && flutter test
```

Server tests cover `/health` and the `/api/me` authorization matrix
(missing token, bad token, valid token) through routed_testing's
`TestClient` with `assertable_json` assertions on the response bodies.
