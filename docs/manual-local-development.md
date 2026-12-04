# Manual local development

This is an alternative to the [local launcher](./local-development.md). It uses
the separate `docker-compose.yml` stack and its own database and broker
volumes, not the launcher's isolated test stack. Development credentials and
HTTP endpoints must not be used in shared or production environments.

For the AppHost orchestration path, use `aspire run --project src/AppHost/AppHost.csproj`
as documented in [local development](./local-development.md#aspire-apphost-orchestration-115).

## Dependencies and secrets

Copy `.env.example` to `.env` and replace every placeholder with a strong,
local-only credential. Do not commit the file. Start SQL Server, RabbitMQ, and
Keycloak explicitly with:

```powershell
docker compose -f docker-compose.yml up -d
```

SQL Server is exposed on port 1433, RabbitMQ on 5672 (management UI 15672),
and Keycloak on 8080. The imported Keycloak realm includes the `chopchop-web`
client and the `review-moderator`, `admin`, and `pro-chef` roles
([ADR 0008](./adr/0008-admin-and-pro-chef-roles.md)); the realm emits a role's
permissions in the access token `permissions` claim. An existing local realm is
not updated by re-importing: add the roles and the "Realm roles as permissions"
mapper manually or recreate the realm. Create a local user through realm
registration and assign a role in Keycloak only when testing it. The browser
client uses Auth0, so its tokens will not work with
APIs configured for Keycloak; configure the APIs for Auth0 to use that client.

In the shell used for migrations, set the Development environment and configure
local secrets. Replace the bracketed values; never commit them.

```powershell
$env:ASPNETCORE_ENVIRONMENT = "Development"
$connection = "Server=localhost,1433;Database=ChopChop;User Id=sa;Password=<your-sql-password>;Encrypt=True;TrustServerCertificate=True"
$rabbit = "amqp://<rabbit-user>:<rabbit-password>@localhost:5672/"

dotnet user-secrets set "ConnectionStrings:ChopChop" $connection --project src\AiRecipeGeneration.Api
dotnet user-secrets set "Messaging:ConnectionString" $rabbit --project src\AiRecipeGeneration.Api
dotnet user-secrets set "ConnectionStrings:ChopChop" $connection --project src\InteractiveReview.Api
dotnet user-secrets set "Messaging:ConnectionString" $rabbit --project src\InteractiveReview.Api
dotnet user-secrets set "ConnectionStrings:ChopChop" $connection --project src\RecipeManagement.Api
dotnet user-secrets set "ConnectionStrings:ChopChop" $connection --project src\Cookbook.Api
```

For AI generation, also set `AzureOpenAI:Endpoint`, `AzureOpenAI:Deployment`,
and `AzureOpenAI:ApiKey` as user secrets on `src\AiRecipeGeneration.Api`.
The endpoint is the Azure resource URL; the adapter appends
`/openai/v1/chat/completions`.

## Migrations and startup

From the repository root, apply the migrations for the services you run:

```powershell
dotnet ef database update --project src\AiRecipeGeneration.Data --startup-project src\AiRecipeGeneration.Api --context AiRecipeDbContext
dotnet ef database update --project src\InteractiveReview.Data --startup-project src\InteractiveReview.Api --context InteractiveReviewDbContext
dotnet ef database update --project src\RecipeManagement.Data --startup-project src\RecipeManagement.Api --context RecipeManagementDbContext
$env:ConnectionStrings__Cookbook = $connection
dotnet ef database update --project src\Cookbook.Data --startup-project src\Cookbook.Api --context CookbookDbContext
```

Each service owns its DbContext, migrations, and tables. Do not modify another
service's tables. Every API can be started independently from the repository
root in its own terminal:

```powershell
dotnet run --project src\UserService.Api
dotnet run --project src\MealPlanner.Api
dotnet run --project src\RecipeManagement.Api
dotnet run --project src\Cookbook.Api
dotnet run --project src\Pantry.Api
dotnet run --project src\Equipment.Api
dotnet run --project src\AiRecipeGeneration.Api
dotnet run --project src\InteractiveReview.Api
```

Configure each API's own connection string, authentication settings, and
optional service dependencies before starting it. All service hosts expose
their public health endpoint at `/health`.

In another terminal, copy `src\ChopChop.Client\.env.example` to `.env.local`
if needed, then run `npm ci` and `npm run dev` from `src\ChopChop.Client`.
The client uses port 5173 for this manual setup. Its `.env.local` contains
public API URLs and Auth0 settings, never client secrets.

## User Service profile pictures

User Service stores uploaded profile pictures on the local filesystem. Set an
absolute storage folder outside the repository and any web root as a user
secret. `appsettings.Development.json` contains only a `<your-user>`
placeholder, which is not a valid Windows path, so uploads fail until this is
set.

To use User Service from the browser client, set these user secrets on
`src\UserService.Api`:

```powershell
dotnet user-secrets set "Auth:Authority" "https://<your-auth0-domain>/" --project src\UserService.Api
dotnet user-secrets set "Auth:Audience" "https://api.chopchop.local/user-service" --project src\UserService.Api
dotnet user-secrets set "Cors:AllowedOrigins:0" "http://localhost:5173" --project src\UserService.Api
dotnet user-secrets set "ProfilePictures:RootPath" "$env:LOCALAPPDATA\ChopChop\UserService\ProfilePictures" --project src\UserService.Api
```

In `src\ChopChop.Client`, copy `.env.example` to `.env.local` and set the
User Service values:

```dotenv
VITE_USER_SERVICE_API_URL=http://localhost:5199
VITE_AUTH0_USER_SERVICE_AUDIENCE=https://api.chopchop.local/user-service
```

Then apply the User Service migrations, including `AddUserProfilePicture`:

```powershell
dotnet ef database update --project src\UserService.Data --startup-project src\UserService.Api --context UserServiceDbContext --connection "Server=(localdb)\MSSQLLocalDB;Database=ChopChopUserService;Trusted_Connection=True;TrustServerCertificate=True"
```

Uploads use `PUT /api/v1/users/{id}/profile-picture` (multipart/form-data,
JPEG or PNG, max 1 MB). Never commit the storage folder or its contents.

## Auth0

For the manual client origin, Auth0 must allow `http://localhost:5173/` as a
callback and logout URL and `http://localhost:5173` as a web origin. Configure
each API's `Auth:Authority` and its own `Auth:Audience` using local user
secrets. The audience must match the corresponding client setting. Use
separate RS256 resource servers, enable RBAC and permissions in access tokens,
and grant only the permissions needed by each role. In particular,
`reviews.moderate`, `users.admin`, and `recipes.admin` are reserved for the Admin
role (and `reviews.moderate` also for moderators); see
[ADR 0008](./adr/0008-admin-and-pro-chef-roles.md) and the Reviews caveat in the
[classmate Auth0 guide](./auth0-classmate-setup.md).

Do not grant the SPA Auth0 Management API permissions or put an OAuth client
secret in browser configuration. APIs validate signed tokens and permissions;
an opaque subject receives a deterministic internal identifier and is not
automatically linked to an account from another identity provider.

For validation commands and security requirements, see
[milestone 4 security operations](./milestone-4-security-operations.md).

## AppHost notes and known limits

When using AppHost instead of this manual compose flow:

- Start with `aspire run --project src/AppHost/AppHost.csproj` from the
  repository root.
- Before first AppHost run, set the Auth0 domain parameter once (domain only,
  no `https://`) or enter it in the dashboard unresolved-parameters banner:
  `dotnet user-secrets set "Parameters:auth0-domain" "<auth0-domain>" --project src/AppHost`.
- Resource names are `sql`, `rabbitmq`, `recipes`, `cookbook`, `users`,
  `equipment`, `ai`, `reviews`, `meal-planner`, `pantry`, and `client`.
- The SQL SA password is generated by Aspire and visible in the dashboard;
  never commit it.
- All 8 APIs receive Auth0 settings from AppHost: `Auth__Authority` from the
  `auth0-domain` parameter, `Auth__RequireHttpsMetadata=true`, and per-API
  `Auth__Audience` (`https://api.chopchop.local/ai-recipe-generation`,
  `https://api.chopchop.local/interactive-review`,
  `https://api.chopchop.local/recipe-management`,
  `https://api.chopchop.local/cookbook`,
  `https://api.chopchop.local/meal-planner`,
  `https://api.chopchop.local/pantry`,
  `https://api.chopchop.local/equipment`, and
  `https://api.chopchop.local/user-service`).
- The browser client still requires `src/ChopChop.Client/.env.local` with the
  Auth0 values and API audiences; never commit `.env.local`.
- Run EF migration commands with `--no-build` while AppHost is running.
- `MealPlanner` and `Equipment` migrations use `--startup-project` pointing to
  their Data project; `Equipment` also requires
  `$env:ConnectionStrings__Equipment = $connection`.
- `Pantry` migration requires temporary shell values:
  `ASPNETCORE_ENVIRONMENT=Development`,
  `Auth__Authority=http://localhost:8080/realms/chopchop`,
  `Auth__Audience=pantry-api`, and `Auth__RequireHttpsMetadata=false`.
- Stop AppHost before starting an API directly with `dotnet run --project ...`
  because Aspire's proxy keeps service ports while AppHost is active.
