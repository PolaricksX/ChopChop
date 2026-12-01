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

**Live walkthrough:**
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

- Ran our read-only Code Review agent (`.github/agents/code-review.agent.md`) on `src/User.Api/Controllers/UserController.cs` (a first run on two files was stopped after 16 minutes without completing). It reported anonymous access on `GET /users` (line 25) and `GET /users/{id}` (line 35), which matches Finding 3, and domain exception messages returned by `ValidationProblem(ex.Message)` (lines 60 and 85), which I checked and rejected (see Considered and rejected). Their repository was unchanged (`git status` clean).

## Confirmed findings

### Finding 1: MVC client cannot start from the documented setup

Area: secrets (configuration)
Severity: P3
Work item: https://dev.azure.com/2468641/Home%20Service%20Booking%20Platform/_workitems/edit/66/

Evidence:
- Command: `dotnet run --project src/HomeServiceBookingPlatform.Client --launch-profile https`
- Result: `InvalidOperationException: Authentication:Authority is required` at `src/HomeServiceBookingPlatform.Client/Program.cs` line 12.
- `src/HomeServiceBookingPlatform.Client/appsettings.json` and `appsettings.Development.json` contain no `Authentication` section.
- `docs/integration.md` lists `Authentication:Authority`, `ClientId`, `ClientSecret` and `AllowHttpMetadata` as required, but only gives a setup command for `ClientSecret`.
- The APIs commit their non-secret authority in `appsettings.Development.json` (for example `src/User.Api/appsettings.Development.json`); the client does not.

Impact: A team member or reviewer cloning the branch and following the documented steps cannot start the web application without guessing configuration values that are not in the repository or the docs.

### Finding 2: Profile picture feature is not implemented

Area: profile picture
Severity: P1
Work item: https://dev.azure.com/2468641/Home%20Service%20Booking%20Platform/_workitems/edit/67/

Evidence:
- `src/User.Api/Controllers/UserController.cs` has only `GetAll`, `GetById` (both `[AllowAnonymous]`), `Create` and `Update` (both `UsersManage` policy). There is no picture route and no route for the signed-in user's own profile.
- `git grep -n -i "IFormFile"`: no results in the repository.
- `git grep -n -i "picture"`: results only in `docs/`.
- `git grep -n -i "upload"`: results only in `docs/contracts.md:17`, `docs/security.md:9` (both state upload is not implemented), `.gitignore:224` (unrelated file type) and third-party Bootstrap CSS.
- `git grep -n -i "avatar"`: results are only the `profile-avatar` / `workspace-avatar` CSS classes, which display name initials or fixed text, not an image (`Views/User/Index.cshtml:23`, `Views/Provider/Index.cshtml:23`, `Views/Shared/_Layout.cshtml:65,80`, `wwwroot/css/site.css`).
- `docs/security.md:9`, `docs/contracts.md:17` and `docs/integration.md:56` state that private-profile routes, picture storage, upload validation and cross-device behavior are not implemented or still pending.
- Live: no picture or upload option appears in the running client; the user detail page shows a letter-initial box (see the user detail screenshot above).

Impact: Users cannot upload, view or replace a profile picture, and no picture follows their account across devices. None of the Milestone 4 profile-picture requirements (format and size checks, cross-device persistence, owner-only read and replace, no tokens in the profile, image URL or logs) can be met or verified, because no upload route, storage or tests exist. The threat model defines ownership expectations for future picture access (`docs/security.md:9` and the risk table), but no size limit or allowed formats, so upload validation has no documented limits to test against.

### Finding 3: Anonymous visitors can read every user's email address

Area: authorization
Severity: P2
Work item: https://dev.azure.com/2468641/Home%20Service%20Booking%20Platform/_workitems/edit/68/

Evidence:
- `src/User.Api/Controllers/UserController.cs`: `GetAll` (`GET /users`) and `GetById` (`GET /users/{id}`) are `[AllowAnonymous]` and return `UserResponse`, which includes `email`.
- `src/HomeServiceBookingPlatform.Client/Views/User/Index.cshtml:23` renders `@item.Email` in the public user list.
- Live: while signed out, the Users list and the user detail page show every user's email (see the Users list and user detail screenshots above).
- `docs/security.md:56` and `docs/contracts.md:21` document this as an intentional classroom directory decision.

Impact: Any caller, without signing in, can list all users and read each user's email by changing the id in the API (`GET /users/{id}`) or the web page (`/User/Details/{id}`). This conflicts with the Milestone 4 authorization requirement that a caller cannot read another user's data by changing an id. The seeded data uses `example.test` addresses, but once real accounts are added, every user's email becomes public. The documented decision records the exposure but does not remove it.

### Finding 4: API guidance does not require endpoint authorization

Area: agent guidance
Severity: P2
Work item: https://dev.azure.com/2468641/Home%20Service%20Booking%20Platform/_workitems/edit/69/

Evidence:
- `git grep -n -i "AllowAnonymous" -- .github`: no results.
- `git grep -n -i "authoriz" -- .github`: no rule requires a protected endpoint to use a named least-privilege policy; most matches refer to human approval (for example `.github/agents/api-service.agent.md:61`).
- `.github/skills/api-endpoints/SKILL.md:41`: "Check authorization behavior only where authorization is actually implemented", so an endpoint created without authorization is never flagged.
- `.github/agents/testing.agent.md:28` asks for authorization tests only "where applicable".

Impact: An agent following this guidance can add an endpoint with no authorization policy, or make one anonymous, without any check reporting it. Finding 3's anonymous email exposure is the kind of gap this guidance does not catch.

## Existing work items searched

Searched the reviewed team's Boards for picture, profile, email, client, authority and authorization before filing. No open work item covered these four findings, so new items #66, #67, #68 and #69 were created.

## Areas checked with no finding

- **Authentication:** `docs/security.md` documents signature, issuer, audience and expiry validation, and their automated security tests cover invalid signature, issuer, audience, expired and missing-expiry tokens. All 764 tests passed in Run 2. Booking identity comes from the validated token mapping, not a client-supplied id (`docs/contracts.md`, Booking section).
- **Layering:** `git grep -n "EntityFrameworkCore" -- "src/*Domain*"` and `git grep -n "Microsoft.AspNetCore" -- "src/*Domain*"` returned no results. `UserController` delegates to `UserApplicationService` and stays thin.
- **Client over HTTP:** `git grep -n "ProjectReference" -- "src/HomeServiceBookingPlatform.Client/*.csproj"` returned no results; the client has no backend project references.
- **Secrets:** `git grep -n -i "password"` matched only documentation telling contributors not to commit passwords. `git grep -n -i "secret" -- "*.json"` returned no results. `.mcp.json` contains no token or key.
- **Skills and agents links:** the skills referenced by `.github/agents/api-service.agent.md` (`api-documentation`, `api-endpoints`) exist in `.github/skills/`.

## Considered and rejected

- Developer exception page when clicking Edit while signed out: caused by Keycloak not running on my machine, and the detailed error page only appears in the Development environment. The app correctly required sign-in before allowing an edit. Not a defect in their project.
- Test failures in Run 1: caused by my local folder path (spaces and an apostrophe); all 764 tests passed in a clean path. Environment issue, not a defect in their project.
- Code Review agent: `ValidationProblem(ex.Message)` in `UserController.Create` and `Update` (lines 60 and 85) returns domain exception messages. Rejected: both actions require the `UsersManage` policy, so only an authorized manager receives the message, and `UserDomainException` messages are input-validation text, not internal details or stack traces.

## Skill and agent updates

- **Finding 1 (client cannot start from documented setup):** added a startup check to `.github/skills/validate/SKILL.md`: before finishing, confirm a fresh clone starts using only the documented steps, with every required non-secret setting committed or documented.
- **Finding 2 (profile picture not implemented):** added a requirement-coverage rule to `.github/agents/code-review.agent.md`: report any milestone requirement with no implementation or automated test, even when docs mark it as pending.
- **Finding 3 (anonymous email exposure):** added a rule to `.github/agents/api-services.agent.md`: anonymous endpoints must not return personal data such as email unless the requirement explicitly allows it.
- **Finding 4 (API guidance skips authorization):** no update needed. Our `.github/agents/api-services.agent.md` already requires named least-privilege scope policies, an authenticated fallback policy, and an explicit anonymous health endpoint only.

Each change is one focused addition, kept general. No changes were made to the reviewed team's skills or agents. Recommended updates for their guidance:
- #66: add a step to their validation skill to confirm a fresh clone starts by following only the documented steps.
- #67: add a rule to their review agent to report any milestone requirement with no implementation or automated test.
- #68: add a rule to their API agent that anonymous routes must not return personal data such as email.
- #69: require every protected endpoint to use a named least-privilege policy, make anonymous access explicit, and have the code-review agent report endpoints with no policy or authorization test.

## Confirmed by

- Léa-Maude Montpetit (reviewer): confirmed each finding in the code, docs and running application, as recorded above.
