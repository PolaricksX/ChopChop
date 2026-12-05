# Service project structure

The solution is split by business capability. Each backend service has its own
ASP.NET Core API host, Domain project, and Data project. The API composes its
own service layers; Data depends on that service's Domain. Services share the
cross-cutting `ChopChop.Shared` project, but do not reference one another's
projects, contexts, or repositories.

The React application calls service APIs over HTTP. Each Data project owns its
DbContext, migrations, and tables in the shared SQL Server database.

Each API references `ServiceDefaults` for OpenTelemetry, service discovery, and
the development-only `/alive` endpoint. Existing service-owned `/health`
mappings are retained and are not overridden by ServiceDefaults.

```mermaid
flowchart LR
    Client["React SPA<br/>src/ChopChop.Client"]
    PantryClient["Pantry compatibility SPA<br/>src/Pantry.Client"]
    Shared["ChopChop.Shared<br/>cross-cutting primitives"]
    Database[("Shared SQL Server<br/>service-owned tables")]

    subgraph UserService["User Service"]
        UserApi["UserService.Api"]
        UserData["UserService.Data"]
        UserDomain["UserService.Domain"]
        UserApi --> UserData
        UserApi --> UserDomain
        UserData --> UserDomain
    end
    subgraph MealPlanner["Meal Planner"]
        MealApi["MealPlanner.Api"]
        MealData["MealPlanner.Data"]
        MealDomain["MealPlanner.Domain"]
        MealApi --> MealData
        MealApi --> MealDomain
        MealData --> MealDomain
    end
    subgraph RecipeManagement["Recipe Management"]
        RecipeApi["RecipeManagement.Api"]
        RecipeData["RecipeManagement.Data"]
        RecipeDomain["RecipeManagement.Domain"]
        RecipeApi --> RecipeData
        RecipeApi --> RecipeDomain
        RecipeData --> RecipeDomain
    end
    subgraph Cookbook["Cookbook"]
        CookbookApi["Cookbook.Api"]
        CookbookData["Cookbook.Data"]
        CookbookDomain["Cookbook.Domain"]
        CookbookApi --> CookbookData
        CookbookApi --> CookbookDomain
        CookbookData --> CookbookDomain
    end
    subgraph Pantry["Pantry"]
        PantryApi["Pantry.Api"]
        PantryData["Pantry.Data"]
        PantryDomain["Pantry.Domain"]
        PantryApi --> PantryData
        PantryApi --> PantryDomain
        PantryData --> PantryDomain
    end
    subgraph Equipment["Equipment"]
        EquipmentApi["Equipment.Api"]
        EquipmentData["Equipment.Data"]
        EquipmentDomain["Equipment.Domain"]
        EquipmentApi --> EquipmentData
        EquipmentApi --> EquipmentDomain
        EquipmentData --> EquipmentDomain
    end
    subgraph AiRecipeGeneration["AI Recipe Generation"]
        AiApi["AiRecipeGeneration.Api"]
        AiData["AiRecipeGeneration.Data"]
        AiDomain["AiRecipeGeneration.Domain"]
        AiApi --> AiData
        AiApi --> AiDomain
        AiData --> AiDomain
    end
    subgraph InteractiveReview["Interactive Review"]
        ReviewApi["InteractiveReview.Api"]
        ReviewData["InteractiveReview.Data"]
        ReviewDomain["InteractiveReview.Domain"]
        ReviewApi --> ReviewData
        ReviewApi --> ReviewDomain
        ReviewData --> ReviewDomain
    end

    Client -->|"HTTP / JSON"| UserApi
    Client -->|"HTTP / JSON"| MealApi
    Client -->|"HTTP / JSON"| RecipeApi
    Client -->|"HTTP / JSON"| CookbookApi
    Client -->|"HTTP / JSON"| PantryApi
    Client -->|"HTTP / JSON"| EquipmentApi
    Client -->|"HTTP / JSON"| AiApi
    Client -->|"HTTP / JSON"| ReviewApi
    PantryClient -->|"HTTP / JSON"| PantryApi

    UserApi -.-> Shared
    MealApi -.-> Shared
    RecipeApi -.-> Shared
    CookbookApi -.-> Shared
    PantryApi -.-> Shared
    PantryData -.-> Shared
    EquipmentApi -.-> Shared
    EquipmentData -.-> Shared
    AiApi -.-> Shared
    AiData -.-> Shared
    ReviewApi -.-> Shared
    ReviewData -.-> Shared

    UserData --> Database
    MealData --> Database
    RecipeData --> Database
    CookbookData --> Database
    PantryData --> Database
    EquipmentData --> Database
    AiData --> Database
    ReviewData --> Database
```

Dependencies shown by solid arrows are project references. Dashed arrows show
the permitted cross-cutting shared-library reference. There are no direct
service-to-service project references. `Pantry.Client` is a compatibility
frontend; the unified `ChopChop.Client` is the primary application.

The `Solution.sln` includes each API, Data, and Domain project and its
associated tests. Run an individual API from the repository root with
`dotnet run --project src\<ServiceName>.Api`; local connection strings and
other required settings are provided through environment variables or .NET
user secrets. See [manual local development](./manual-local-development.md)
for local dependencies and configuration.
