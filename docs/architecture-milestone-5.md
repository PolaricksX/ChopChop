# Milestone 5 Architecture: Deployment Diagram and Boundary Rationale

## Scope and evidence

This document is based on:
- `docs/Services Diagram.png` (Milestone 1 service set)
- `docs/service-project-structure.md`
- `docs/milestone-3-architecture-reflection.md`
- `docs/adr/`
- `src/AppHost/Program.cs`
- deployment-related repo configuration (`docker-compose.yml`, `infra/auth0/`, `infra/keycloak/`, `infra/sql/`)

Azure Container Apps / Azure Container Registry deployment artifacts are not present in this repository today, so Azure deployment nodes below are marked **planned**.

## Deployment diagram (Milestone 5)

```mermaid
flowchart LR
    User["End user browser"]

    subgraph Local["Local orchestration (implemented): Aspire AppHost src/AppHost"]
        AppHost["AppHost<br/>resource orchestrator"]
        Client["client<br/>src/ChopChop.Client<br/>Capability: unified React SPA<br/>External endpoint"]

        Recipes["recipes<br/>src/RecipeManagement.Api<br/>Capability: recipe drafts, publish/search, admin recipe controls<br/>External endpoint"]
        Cookbook["cookbook<br/>src/Cookbook.Api<br/>Capability: folders + saved recipe references<br/>External endpoint"]
        Users["users<br/>src/UserService.Api<br/>Capability: user profiles + profile pictures + admin user controls<br/>External endpoint"]
        MealPlanner["meal-planner<br/>src/MealPlanner.Api<br/>Capability: meal plans + meal entries<br/>External endpoint"]
        Pantry["pantry<br/>src/Pantry.Api<br/>Capability: per-user pantry inventory<br/>External endpoint"]
        Equipment["equipment<br/>src/Equipment.Api<br/>Capability: per-user cookware/appliances inventory<br/>External endpoint"]
        AI["ai<br/>src/AiRecipeGeneration.Api<br/>Capability: async AI recipe generation workflow<br/>External endpoint"]
        Reviews["reviews<br/>src/InteractiveReview.Api<br/>Capability: recipe reviews + moderation<br/>External endpoint"]

        SQL[("sql<br/>SQL Server<br/>AppHost-managed container<br/>port 14330")]
        Rabbit[("rabbitmq<br/>RabbitMQ<br/>AppHost-managed container")]
    end

    Auth0[("Auth0 OIDC issuer<br/>External endpoint")]

    subgraph Azure["Azure deployment target (planned)"]
        ACR[("Azure Container Registry (planned)")]
        ACAEnv[("Azure Container Apps Environment (planned)")]
        ACAClient["Container App: client (planned ingress)"]
        ACAApis["Container Apps: recipes/cookbook/users/meal-planner/pantry/equipment/ai/reviews (planned ingress model)"]
    end

    User --> Client
    Client -->|"HTTP/JSON DTO contracts"| Recipes
    Client -->|"HTTP/JSON DTO contracts"| Cookbook
    Client -->|"HTTP/JSON DTO contracts"| Users
    Client -->|"HTTP/JSON DTO contracts"| MealPlanner
    Client -->|"HTTP/JSON DTO contracts"| Pantry
    Client -->|"HTTP/JSON DTO contracts"| Equipment
    Client -->|"HTTP/JSON DTO contracts"| AI
    Client -->|"HTTP/JSON DTO contracts"| Reviews

    Recipes --> SQL
    Cookbook --> SQL
    Users --> SQL
    MealPlanner --> SQL
    Pantry --> SQL
    Equipment --> SQL
    AI --> SQL
    Reviews --> SQL

    MealPlanner --> Rabbit
    Pantry --> Rabbit
    Equipment --> Rabbit
    AI --> Rabbit
    Reviews --> Rabbit

    Client -->|"OIDC login (PKCE)"| Auth0
    Recipes -->|"JWT validation (Auth:Authority/Auth:Audience)"| Auth0
    Cookbook -->|"JWT validation"| Auth0
    Users -->|"JWT validation"| Auth0
    MealPlanner -->|"JWT validation"| Auth0
    Pantry -->|"JWT validation"| Auth0
    Equipment -->|"JWT validation"| Auth0
    AI -->|"JWT validation"| Auth0
    Reviews -->|"JWT validation"| Auth0

    AppHost -.->|"orchestrates"| Client
    AppHost -.->|"orchestrates"| Recipes
    AppHost -.->|"orchestrates"| Cookbook
    AppHost -.->|"orchestrates"| Users
    AppHost -.->|"orchestrates"| MealPlanner
    AppHost -.->|"orchestrates"| Pantry
    AppHost -.->|"orchestrates"| Equipment
    AppHost -.->|"orchestrates"| AI
    AppHost -.->|"orchestrates"| Reviews
    AppHost -.->|"orchestrates"| SQL
    AppHost -.->|"orchestrates"| Rabbit

    ACR --> ACAEnv
    ACAEnv --> ACAClient
    ACAEnv --> ACAApis
```

## Boundary rationale

The solution is split by business capability so each service can evolve independently while preserving strict ownership (`docs/service-project-structure.md`, ADR 0002, `docs/milestone-3-architecture-reflection.md`). Each backend service is layered as Domain + Data + API. Domain holds rules/invariants, Data owns persistence/integration adapters, and API owns HTTP contracts/auth/policies. APIs do not reference other services' Data/Domain projects.

### Capability ownership by service
- **Recipe Management (`recipes`)**: recipe draft lifecycle, publishing, search, and admin recipe moderation actions.
- **Cookbook (`cookbook`)**: user folders and saved recipe references.
- **User Service (`users`)**: user profile lifecycle and private profile-picture handling, plus admin user disable/read routes.
- **Meal Planner (`meal-planner`)**: meal plans and dated meal entries.
- **Pantry (`pantry`)**: per-user pantry inventory and state transitions.
- **Equipment (`equipment`)**: per-user equipment/appliance inventory and availability.
- **AI Recipe Generation (`ai`)**: asynchronous generation requests/status/confirmation workflow.
- **Interactive Review (`reviews`)**: review submission/update/delete and moderation queue/actions.

### Boundary rules and cross-boundary data movement
- **Client/API boundary:** data crosses through versioned HTTP/JSON DTO contracts only (no EF entities exposed).
- **Service/database boundary:** one shared SQL Server instance is used, but each service owns its own DbContext/migrations/tables and may not read/write another service's tables directly.
- **Service/service boundary:** no direct project references; cross-service integration is via explicit contracts/events only.
- **Event boundary (RabbitMQ):** outbox persistence + dispatch is implemented in AI Recipe Generation (`src/AiRecipeGeneration.Api/Services/OutboxDispatcher.cs`), Interactive Review (`src/InteractiveReview.Api/Services/OutboxDispatcher.cs`), Pantry (`src/Pantry.Api/Services/OutboxDispatcher.cs`), Equipment (`src/Equipment.Api/Services/EquipmentOutboxDispatcher.cs`), and Meal Planner (`src/MealPlanner.Data/RabbitMqOutboxPublisher.cs`), each with service-owned outbox records and correlation metadata. Recipe Management currently defines an outbox entity/table (`src/RecipeManagement.Data/OutboxMessage.cs`) but no dispatcher is wired in `src/RecipeManagement.Api/Program.cs`.
- **Identity boundary (Auth0/OIDC):** ownership is derived from validated token subject claims, not request payloads.
- **External AI provider boundary:** AI provider access is isolated behind `IAiRecipeProvider` (ADR 0005), with explicit configuration and no secret-in-source.

### Not yet deployed
- **Azure Container Apps environment and Azure Container Registry are planned**, not implemented in repo deployment artifacts yet.
- Any production ingress topology (single public frontend vs per-API public ingress/private internal routes) is therefore **planned** and must be finalized with deployment IaC/workflow artifacts.
