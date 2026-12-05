# Start ChopChop Locally

These steps start the complete ChopChop site with Auth0 authentication and
sample data on Windows. An explicit local-auth mode is available for testing
without an identity-provider account.

## Requirements

Install and start Docker Desktop, install Git, the .NET 10 SDK, and Node.js
22.12 or newer (which includes npm).

## First-time setup

In PowerShell, clone the repository and create its local test password file:

```powershell
git clone https://github.com/PolaricksX/ChopChop.git
Set-Location ChopChop
Copy-Item .env.test.example .env.test
notepad .env.test
```

In Notepad, replace the `TEST_DB_PASSWORD` placeholder with a strong local-only
password, save the file, and close Notepad. Do not commit `.env.test`. Password must meet SQL Server complexity requirements.
Docker Compose resolves quoting and dollar-sign escapes in this file. Keep the
password unchanged after the database and broker are initialized: their
credentials are stored in the persistent volumes.

Install the browser client dependencies:

```powershell
Set-Location src\ChopChop.Client
if (-not (Test-Path .env.local)) { Copy-Item .env.example .env.local }
npm ci
Set-Location ..\..
```

For the default Auth0 mode, set `CHOPCHOP_AUTH0_DOMAIN` to the tenant hostname
shown in the client `.env.local` file (without `https://`). The client
`.env.local` must contain the Auth0 client settings and API audiences configured
for this project. The launcher passes the tenant authority and each API's
audience to its service process; it does not read or modify `.env.local`.
The `.env.example` values are public SPA configuration, not client secrets.

In PowerShell, set the launcher domain before starting:

```powershell
$env:CHOPCHOP_AUTH0_DOMAIN = "dev-z0oytbo8xgsxujpl.ca.auth0.com"
```

## Start the site

From the repository root, run:

```powershell
dotnet run --project tools\ChopChop.LocalLauncher
```

Wait for startup to finish, then open <http://127.0.0.1:5174>. The launcher
starts the local database and message broker, applies migrations and sample
data, builds the APIs, and starts the browser client. Auth0 is enabled by
default; the identity provider must allow `http://127.0.0.1:5174/` as a
callback and logout URL and `http://127.0.0.1:5174` as a web origin.
Development authentication is disabled in this mode. The isolated SQL Server
uses `127.0.0.1,1435` on the host.

To run the same stack without signing in to Auth0, opt in to the local
development identity:

```powershell
dotnet run --project tools\ChopChop.LocalLauncher -- --local-auth
```

The local-auth mode enables the fixed development identity only on the local
development stack and does not use Auth0 credentials.

Press Ctrl+C in the launcher terminal to stop the site. The local database and
broker data are preserved. For later starts, run the launcher command again
from the repository root; repeat `npm ci` only if the client dependencies need
to be installed or updated.

## Profile pictures

The launcher does not configure profile picture storage. Before uploading a
profile picture, set the storage folder once with .NET user secrets:

```powershell
dotnet user-secrets set "ProfilePictures:RootPath" "$env:LOCALAPPDATA\ChopChop\UserService\ProfilePictures" --project src\UserService.Api
```

## AI provider and security operations

For AI generation, configure `AzureOpenAI:Endpoint`, `AzureOpenAI:Deployment`,
and `AzureOpenAI:ApiKey` using .NET user secrets on `src\AiRecipeGeneration.Api`.
The adapter appends `/openai/v1/chat/completions` to the endpoint. Never commit
the API key, database or broker passwords, or OAuth secrets.

See [milestone 4 security operations](./milestone-4-security-operations.md)
for CI and repository administration requirements.

For running services individually with the separate manual Compose stack, see
[manual local development](./manual-local-development.md).

## Aspire AppHost orchestration (#115)

AppHost is an alternative local orchestration path for the full stack. Stop the
launcher and any running `docker compose` stack first to avoid port conflicts.

Requirements: Docker Desktop running, and the Aspire CLI installed once with
`irm https://aspire.dev/install.ps1 | iex` (then reopen the terminal and check
`aspire --version`).

Before first AppHost run, set the Auth0 domain parameter once (domain only, no
`https://`), or provide it in the dashboard banner for unresolved parameters:

```powershell
dotnet user-secrets set "Parameters:auth0-domain" "<auth0-domain>" --project src/AppHost
```

The AppHost configures all 8 APIs with Auth0 settings: `Auth__Authority` from
the `auth0-domain` parameter, `Auth__RequireHttpsMetadata=true`, and each API's
own `Auth__Audience` (`ai-recipe-generation`, `interactive-review`,
`recipe-management`, `cookbook`, `meal-planner`, `pantry`, `equipment`, and
`user-service` under `https://api.chopchop.local/...`).

`src/ChopChop.Client/.env.local` must contain the Auth0 client values and API
audiences used by the browser app. Never commit `.env.local`.

From the repository root:

```powershell
aspire run --project src/AppHost/AppHost.csproj
```

AppHost resources and names:

| Resource name | Type | Project path / backing resource | External endpoint |
| --- | --- | --- | --- |
| `sql` | SQL Server container | AppHost-managed SQL Server with persistent volume | `localhost:14330` |
| `rabbitmq` | RabbitMQ container | AppHost-managed RabbitMQ with persistent volume | Shown in Aspire dashboard |
| `recipes` | .NET API | `src/RecipeManagement.Api` | HTTP endpoint shown in Aspire dashboard |
| `cookbook` | .NET API | `src/Cookbook.Api` | HTTP endpoint shown in Aspire dashboard |
| `users` | .NET API | `src/UserService.Api` | HTTP endpoint shown in Aspire dashboard |
| `equipment` | .NET API | `src/Equipment.Api` | HTTP endpoint shown in Aspire dashboard |
| `ai` | .NET API | `src/AiRecipeGeneration.Api` | HTTP endpoint shown in Aspire dashboard |
| `reviews` | .NET API | `src/InteractiveReview.Api` | HTTP endpoint shown in Aspire dashboard |
| `meal-planner` | .NET API | `src/MealPlanner.Api` | HTTP endpoint shown in Aspire dashboard |
| `pantry` | .NET API | `src/Pantry.Api` | HTTP endpoint shown in Aspire dashboard |
| `client` | Vite app | `src/ChopChop.Client` | `http://localhost:5173` |

The SQL SA password is generated by Aspire for the `sql` resource and is shown
in the Aspire dashboard resource details. Never commit this password.

### AppHost migration flow (while `aspire run` is running)

Use a second terminal and keep AppHost running. Use `--no-build` for migration
commands while AppHost is running:

```powershell
$sqlPassword = "<generated-from-aspire-dashboard>"
$connection = "Server=localhost,14330;Database=ChopChop;User Id=sa;Password=$sqlPassword;Encrypt=True;TrustServerCertificate=True"

dotnet ef database update --project src\AiRecipeGeneration.Data --startup-project src\AiRecipeGeneration.Api --context AiRecipeDbContext --connection $connection --no-build
dotnet ef database update --project src\InteractiveReview.Data --startup-project src\InteractiveReview.Api --context InteractiveReviewDbContext --connection $connection --no-build
dotnet ef database update --project src\RecipeManagement.Data --startup-project src\RecipeManagement.Api --context RecipeManagementDbContext --connection $connection --no-build
dotnet ef database update --project src\Cookbook.Data --startup-project src\Cookbook.Api --context CookbookDbContext --connection $connection --no-build
dotnet ef database update --project src\MealPlanner.Data --startup-project src\MealPlanner.Data --context MealPlannerDbContext --connection $connection --no-build
$env:ConnectionStrings__Equipment = $connection
dotnet ef database update --project src\Equipment.Data --startup-project src\Equipment.Data --context EquipmentDbContext --connection $connection --no-build
$env:ASPNETCORE_ENVIRONMENT = "Development"
$env:Auth__Authority = "http://localhost:8080/realms/chopchop"
$env:Auth__Audience = "pantry-api"
$env:Auth__RequireHttpsMetadata = "false"
dotnet ef database update --project src\Pantry.Data --startup-project src\Pantry.Api --context PantryDbContext --connection $connection --no-build
dotnet ef database update --project src\UserService.Data --startup-project src\UserService.Api --context UserServiceDbContext --connection $connection --no-build
```

If you need to run an API directly, stop `aspire run` first because Aspire's
proxy keeps the service ports while AppHost is active. Example:

```powershell
dotnet run --project src/RecipeManagement.Api
```

AppHost now injects Auth0 settings for all 8 APIs, including `meal-planner` and
`pantry`, from the shared `auth0-domain` parameter and per-API audiences.

## Azure deployment with Azure Developer CLI (azd)

This repo is initialized for `azd` deployment from the existing AppHost (`azure.yaml` points to `src/AppHost/AppHost.csproj`).

Use a disposable environment and deploy with:

```powershell
azd auth login
azd env set AZURE_AUTH0_CLIENT_ID "<Auth0 SPA client ID>"
azd up
```

For this project, prefer `azd up` because it is already initialized from the AppHost and keeps provisioning + deploy in one repeatable command for team demos.

Use the client ID from the Auth0 single-page application, not its client
secret. The deployed `client` Container App serves the website and receives
its public Auth0 and API settings at runtime. After deployment, add the
client's HTTPS URL with a trailing `/` to the Auth0 application's Allowed
Callback URLs and Allowed Logout URLs, and add its origin without the trailing
slash to Allowed Web Origins. The API containers allow this client origin.
These settings are public browser configuration; do not put secrets in them.
Check the `client` endpoint printed by `azd up` or its Application URL in the
Azure portal. The SQL database also needs the service migrations applied
before database-backed features can work; deployment alone does not apply them.
The users service stores profile pictures in a dedicated Azure Files share.
The share persists across container restarts and incurs Azure storage charges.

The generated Container Apps environment uses Workload Profiles mode with a
Consumption profile. Express mode does not support the Aspire dashboard or
the Azure Files mounts used by SQL Server and RabbitMQ. If an earlier
deployment created an Express environment, create a new azd environment and
rerun `azd up`; do not assume the existing environment can be converted:

```powershell
azd env new <new-environment-name>
azd env set AZURE_AUTH0_CLIENT_ID "<Auth0 SPA client ID>"
azd up
```

Select the desired subscription and location and re-enter any required
parameters when prompted. This creates a separate resource group; the failed
environment and its resources are not removed automatically and may incur
charges. Review them before any cleanup. Regenerating the infrastructure
may overwrite the explicit environment mode in
`infra/aca-env/aca-env.module.bicep` and the per-service deployment modules in
`src/AppHost/infra/`, including the client origin and SQL ingress settings.

Secrets must not be committed. Keep local secrets in user secrets/environment variables and set Azure-side values using Container App secrets, environment parameters, or Key Vault references.

After the demo, tear down resources:

```powershell
azd down --purge
```

Alternative cleanup is deleting the resource group in Azure Portal/CLI.
