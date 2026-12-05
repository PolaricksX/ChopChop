# Milestone 5 AppHost Plan (#115)

## Status

Plan for **AppHost-only scope** (Léa-Maude ownership), based on:

- `copilot-instructions.md`
- Issue #115 acceptance criteria
- Repository research completed in this branch

No service or client code changes are included in this plan.
Approved at Gate 1 by Léa-Maude Montpetit on 2026-12-04.

## Fixed inputs from approved decisions

This plan treats the following as locked:

1. New `src/AppHost/AppHost.csproj` (.NET 10, `Microsoft.NET.Sdk`) using `DistributedApplication.CreateBuilder(args)`.
2. No Keycloak resource in AppHost.
3. One SQL Server container resource + persistent volume + one database, wired with existing per-service connection-string keys.
4. One RabbitMQ container resource + persistent volume, wired with existing per-service config keys.
5. Register all 8 APIs with `AddDotnetProject("name", "path")` using names:
   - `recipes`, `cookbook`, `users`, `equipment`, `ai`, `reviews`, `meal-planner`, `pantry`
6. Register `src/ChopChop.Client` as a Vite app named `client`, external endpoint, with existing `VITE_*_API_URL` variables from endpoint references.
7. Do not modify service code or client code.
8. Add names/endpoints/start command documentation to architecture/startup docs.
9. Validation evidence must include: healthy dashboard, one cross-service journey, one direct `dotnet run --project ...` API startup.
10. Documentation targets for #8 are approved: `docs/local-development.md` and `docs/manual-local-development.md`.
11. Adding `Aspire.Hosting.JavaScript` **17.0.1** to central package management is approved for official Vite integration via `AddViteApp`.

## Package/version baseline for planning

NuGet latest stable versions discovered during research:

- `Aspire.Hosting.AppHost`: **17.0.1**
- `Aspire.Hosting.Dotnet`: **17.0.1**
- `Aspire.Hosting.JavaScript`: **17.0.1** (needed for official Vite integration)
- `Aspire.Hosting.SqlServer`: **17.0.1**
- `Aspire.Hosting.RabbitMQ`: **17.0.1**

Official JavaScript hosting integration method for this package line:

- Package: `Aspire.Hosting.JavaScript`
- Method: `AddViteApp` (C#)

CLI note: `aspire` command is not currently installed in this environment, so package additions are planned via central package management edits unless CLI becomes available during implementation.

## Planned file changes (implementation phase)

### New files

- `src/AppHost/AppHost.csproj`
- `src/AppHost/Program.cs`

### Existing files to modify

- `Directory.Packages.props`
  - Add central package versions for:
    - `Aspire.Hosting.AppHost` (17.0.1)
    - `Aspire.Hosting.Dotnet` (17.0.1)
    - `Aspire.Hosting.JavaScript` (17.0.1)
    - `Aspire.Hosting.SqlServer` (17.0.1)
    - `Aspire.Hosting.RabbitMQ` (17.0.1)
- `Solution.sln`
  - Add `src/AppHost/AppHost.csproj`
- `docs/local-development.md`
  - Add AppHost startup command and resource/name/endpoint mapping
- `docs/manual-local-development.md`
  - Add AppHost-oriented run note and name mapping (while retaining manual compose path)

## Planned implementation order

1. Add central Aspire package versions in `Directory.Packages.props`.
2. Create `src/AppHost/AppHost.csproj` with required SDK/package references.
   - Add `UserSecretsId` so the AppHost can store generated SQL credentials in user secrets.
3. Create `src/AppHost/Program.cs` with:
   - `DistributedApplication.CreateBuilder(args)`
   - SQL Server resource + persistent volume + single database resource
   - Fixed SQL host port `14330` to avoid conflict with existing Docker compose SQL port `1433`
   - No SQL password in code or committed config; use Aspire-generated SQL password parameter stored in AppHost user secrets
   - RabbitMQ resource + persistent volume
   - `AddDotnetProject("name", "path")` registrations for all 8 APIs
   - `WithReference` for SQL under each API’s existing connection-string key
   - `WithEnvironment` for RabbitMQ key mapping per API config expectation
   - Vite client registration via `AddViteApp("client", "../ChopChop.Client")` on fixed port `5173`
   - `WithEnvironment` mappings for all existing `VITE_*_API_URL` variables using each API's **HTTP** endpoint reference
   - External endpoints for client + all 8 APIs
4. Add AppHost project to `Solution.sln`.
5. Update startup/architecture docs with stable names, project paths, exposed endpoints, `aspire run` command, SQL password/user-secrets guidance, and migration commands.
6. Capture evidence and verification artifacts required by #115.

## Resource and config mapping to implement

### SQL connection-string key mapping (no service code changes)

- `recipes` -> `ConnectionStrings:ChopChop`
- `cookbook` -> `ConnectionStrings:ChopChop`
- `users` -> `ConnectionStrings:ChopChop` (keep existing fallback behavior untouched)
- `equipment` -> `ConnectionStrings:Equipment`
- `ai` -> `ConnectionStrings:ChopChop`
- `reviews` -> `ConnectionStrings:ChopChop`
- `meal-planner` -> `ConnectionStrings:ChopChop`
- `pantry` -> `ConnectionStrings:Pantry`

### RabbitMQ key mapping

- `ai` -> `Messaging:ConnectionString`
- `reviews` -> `Messaging:ConnectionString`
- `equipment` -> `Messaging:ConnectionString`
- `pantry` -> `Messaging:ConnectionString`
- `meal-planner` -> `RabbitMq:Uri`

### Client env mappings

- `VITE_RECIPE_MANAGEMENT_API_URL` -> `recipes` endpoint
- `VITE_COOKBOOK_API_URL` -> `cookbook` endpoint
- `VITE_USER_SERVICE_API_URL` -> `users` endpoint
- `VITE_EQUIPMENT_API_URL` -> `equipment` endpoint
- `VITE_AI_RECIPE_API_URL` -> `ai` endpoint
- `VITE_INTERACTIVE_REVIEW_API_URL` -> `reviews` endpoint
- `VITE_MEAL_PLANNER_API_URL` -> `meal-planner` endpoint
- `VITE_PANTRY_API_URL` -> `pantry` endpoint

`VITE_DEV_AUTH` is intentionally not set by AppHost.

## Migration plan for empty AppHost SQL database

Because service code must not change and services do not auto-migrate at startup, the docs update will include a one-time migration step after AppHost SQL starts.

Planned documented flow:

1. Start AppHost (`aspire run`) so SQL is running on host port `14330`.
2. Read the generated SQL SA password from AppHost dashboard/resource details or AppHost user secrets.
3. Set a shell variable, then run per-service EF migration commands.

```powershell
$sqlPassword = "<generated-from-apphost>"
$connection = "Server=localhost,14330;Database=ChopChop;User Id=sa;Password=$sqlPassword;Encrypt=True;TrustServerCertificate=True"

dotnet ef database update --project src\AiRecipeGeneration.Data --startup-project src\AiRecipeGeneration.Api --context AiRecipeDbContext --connection $connection
dotnet ef database update --project src\InteractiveReview.Data --startup-project src\InteractiveReview.Api --context InteractiveReviewDbContext --connection $connection
dotnet ef database update --project src\RecipeManagement.Data --startup-project src\RecipeManagement.Api --context RecipeManagementDbContext --connection $connection
dotnet ef database update --project src\Cookbook.Data --startup-project src\Cookbook.Api --context CookbookDbContext --connection $connection
dotnet ef database update --project src\MealPlanner.Data --startup-project src\MealPlanner.Api --context MealPlannerDbContext --connection $connection
dotnet ef database update --project src\Pantry.Data --startup-project src\Pantry.Api --context PantryDbContext --connection $connection
dotnet ef database update --project src\Equipment.Data --startup-project src\Equipment.Api --context EquipmentDbContext --connection $connection
dotnet ef database update --project src\UserService.Data --startup-project src\UserService.Api --context UserServiceDbContext --connection $connection
```

## Risks and mitigations

1. **Aspire package alignment risk**
   - Risk: mixed Aspire major/minor packages can break build/runtime behavior.
   - Mitigation: pin AppHost/Dotnet/JavaScript all to 17.0.1 in central package management.

2. **JavaScript/Vite integration API mismatch risk**
   - Risk: method signatures differ by package version.
   - Mitigation: use `Aspire.Hosting.JavaScript` 17.0.1 and `AddViteApp`; compile-check immediately after wiring.

3. **Aspire CLI not installed risk**
   - Risk: `aspire` command is not currently installed; run/validate commands cannot execute until installed.
   - Mitigation: install Aspire CLI per Lab 15 before Validate/evidence capture.

4. **Docker compose stack collision risk (RabbitMQ ports)**
   - Risk: `docker-compose.yml` binds RabbitMQ ports `5672/15672`; AppHost RabbitMQ will conflict if compose stack is running.
   - Mitigation: stop the `docker-compose.yml` stack before `aspire run`.

5. **Config-key inconsistency across APIs risk**
   - Risk: APIs read different connection-string and broker keys (`ChopChop`/`Pantry`/`Equipment`; `Messaging:ConnectionString` vs `RabbitMq:Uri`).
   - Mitigation: explicit per-service `WithReference`/`WithEnvironment` mapping in AppHost; no assumptions of uniform keys.

## Acceptance-criteria verification plan (#115)

1. **AppHost SDK/packages and `DistributedApplication.CreateBuilder(args)`; `AddDotnetProject` usage**
   - Verify by inspecting `src/AppHost/AppHost.csproj` and `src/AppHost/Program.cs`.
   - Build check: `dotnet build -c Release --no-restore`.

2. **Local SQL/RabbitMQ resources, persistent volumes, service discovery/reference wiring**
   - Verify in `src/AppHost/Program.cs` resource declarations and `.WithReference` / env wiring.

3. **ServiceDefaults note**
   - Verify AppHost changes do not replace service-specific DB health checks and do not edit service code.

4. **Expose client + required APIs; keep internal-only where possible**
   - Verify endpoint exposure declarations in `Program.cs`.
   - For this repository, all 8 APIs are client-facing and therefore exposed by design decision.

5. **`aspire run` stack startup evidence + cross-service journey + direct API startup proof**
   - `aspire run`
   - Capture dashboard screenshot with all resources healthy
   - Execute one cross-service journey from client through at least one API call path
   - Run one API directly: `dotnet run --project src/<Service>.Api`

6. **Documentation of names/project paths/endpoints/local run**
   - Verify updates in startup/architecture docs (planned: `docs/local-development.md` and `docs/manual-local-development.md`).

## Evidence checklist (to produce during implementation)

- Dashboard screenshot showing all AppHost resources healthy
- Command transcript for `aspire run`
- One cross-service journey record (request + observed result)
- One direct API `dotnet run --project ...` transcript
- Final mapping table in docs for names, projects, and endpoints
