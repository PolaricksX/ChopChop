# Milestone 4, Part 2 – Review of the Home Service Booking Platform

Reviewer: Léa-Maude Montpetit

## Reviewed project

- Repository: https://dev.azure.com/2468641/Home%20Service%20Booking%20Platform/_git/HomeServiceBookingPlatform
- Branch: feature/milestone-4-security
- Commit: f373c141265e0fe0d0fcf18c657bb2f9d8178585
- Review date: 2026-11-30

## Build and run

Environment: .NET SDK 10.0.401, Windows.

Followed the solution checks in `docs/integration.md`.

**Run 1: original clone path (local folder path contained spaces and an apostrophe)**
- `dotnet build HomeServiceBookingPlatform.slnx`: succeeded
- `dotnet test HomeServiceBookingPlatform.slnx --nologo`: 764 total, 173 passed, 591 failed, 0 skipped

**Run 2: same commit, folder renamed to a path with no spaces or apostrophe**
- `dotnet test HomeServiceBookingPlatform.slnx --nologo`: 764 total, 764 passed, 0 failed, 0 skipped

The failures in Run 1 were caused by my local folder path, not by their code. No files in their project were changed.

**Live walkthrough (partial):**
- `dotnet run --project HomeServiceBookingPlatform --launch-profile http`: database initialized; host listened on http://localhost:5101 in Development.
- `dotnet run --project src/HomeServiceBookingPlatform.Client --launch-profile https`: failed with `InvalidOperationException: Authentication:Authority is required` (`Program.cs` line 12). See Finding 1.
- To continue, I set `Authentication:Authority`, `ClientId`, `AllowHttpMetadata` and a placeholder `ClientSecret` in my own local user-secrets for the client (authority taken from their API Development settings, client id from `docs/integration.md`). No repository files were changed.
- Result after that: the client started on https://localhost:7100. While signed out, the Users, Providers, Service catalog and Availability pages loaded with seeded data. The Users list and user detail pages display each user's name and email to an anonymous visitor. No profile picture or upload option appears anywhere; user and provider pages show a letter-initial box only.

  ![Users list while signed out, showing names and emails](./users-list-signed-out.png)
  ![User detail while signed out, showing email and letter-initial box instead of a picture](./user-detail-signed-out.png)
  ![Providers list while signed out](./providers-signed-out.png)
  ![Service catalog while signed out](./catalog-signed-out.png)
  ![Availability week view while signed out](./availability-signed-out.png)

- Clicking Edit on a user while signed out started the OpenID Connect sign-in challenge (the app did not allow an anonymous edit). Because Keycloak was not running, the challenge failed with `IDX20803: Unable to obtain configuration from 'http://localhost:8080/realms/home-service/.well-known/openid-configuration'` on the Development exception page. This is expected without Keycloak.

  ![Edit while signed out: OpenID Connect challenge fails because Keycloak is not running](./edit-signed-out-keycloak-error.png)

- Sign-in was not tested: Keycloak and the manual realm setup in `docs/security.md` were not configured.

## Confirmed findings

### Finding 1: MVC client cannot start from the documented setup

Area: documented guidance
Severity: P3
Work item: <pending search of their board>

Evidence:
- Command: `dotnet run --project src/HomeServiceBookingPlatform.Client --launch-profile https`
- Result: `InvalidOperationException: Authentication:Authority is required` at `src/HomeServiceBookingPlatform.Client/Program.cs` line 12.
- `src/HomeServiceBookingPlatform.Client/appsettings.json` and `appsettings.Development.json` contain no `Authentication` section.
- `docs/integration.md` lists `Authentication:Authority`, `ClientId`, `ClientSecret` and `AllowHttpMetadata` as required, but only gives a setup command for `ClientSecret`.
- The APIs commit their non-secret authority in `appsettings.Development.json` (for example `src/User.Api/appsettings.Development.json`); the client does not.

Impact: A team member or reviewer cloning the branch and following the documented steps cannot start the web application without guessing configuration values that are not in the repository or the docs.

## Considered and rejected

To decide:
- Public user directory exposes emails: `GET /users` and `GET /users/{id}` are `[AllowAnonymous]` (`src/User.Api/Controllers/UserController.cs`), and `Views/User/Index.cshtml:23` renders `@item.Email`. Confirmed live: the Users list and user detail pages show every user's email to a
signed-out visitor. Documented as an intentional classroom decision in `docs/security.md` and `docs/contracts.md`; seeded data uses `example.test` addresses.

Rejected:
- Developer exception page when clicking Edit while signed out: caused by Keycloak not running on my machine, and the detailed error page only appears in the Development environment. The app correctly required sign-in before allowing an edit. Not a defect in their project.
- Test failures in Run 1: caused by my local folder path (spaces and an apostrophe); all 764 tests passed in a clean path. Environment issue, not a defect in their project.

## Skill and agent updates

To do.

## Confirmed by

To do.
