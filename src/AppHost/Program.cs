var builder = DistributedApplication.CreateBuilder(args);
var acaEnvironment = builder.AddAzureContainerAppEnvironment("aca-env");
var auth0Domain = builder.AddParameter("auth0-domain", secret: true);
var auth0Authority = Aspire.Hosting.ApplicationModel.ReferenceExpression.Create($"https://{auth0Domain.Resource}/");

var sql = builder.AddSqlServer("sql", port: 14330)
    .WithDataVolume("chopchop-sql-data");

var chopChopDatabase = sql.AddDatabase("ChopChop");

var rabbitMq = builder.AddRabbitMQ("rabbitmq")
    .WithDataVolume("chopchop-rabbitmq-data");

var recipesApi = builder.AddDotnetProject("recipes", "../RecipeManagement.Api/RecipeManagement.Api.csproj")
    .WithEnvironment("ASPNETCORE_ENVIRONMENT", "Development")
    .WithEnvironment("Auth__Authority", auth0Authority)
    .WithEnvironment("Auth__RequireHttpsMetadata", "true")
    .WithEnvironment("Auth__Audience", "https://api.chopchop.local/recipe-management")
    .WaitFor(sql)
    .WithReference(chopChopDatabase, "ChopChop")
    .WithComputeEnvironment(acaEnvironment)
    .WithExternalHttpEndpoints();

var cookbookApi = builder.AddDotnetProject("cookbook", "../Cookbook.Api/Cookbook.Api.csproj")
    .WithEnvironment("ASPNETCORE_ENVIRONMENT", "Development")
    .WithEnvironment("Auth__Authority", auth0Authority)
    .WithEnvironment("Auth__RequireHttpsMetadata", "true")
    .WithEnvironment("Auth__Audience", "https://api.chopchop.local/cookbook")
    .WaitFor(sql)
    .WithReference(chopChopDatabase, "ChopChop")
    .WithComputeEnvironment(acaEnvironment)
    .WithExternalHttpEndpoints();

var usersApi = builder.AddDotnetProject("users", "../UserService.Api/UserService.Api.csproj")
    .WithEnvironment("ASPNETCORE_ENVIRONMENT", "Development")
    .WithEnvironment("Auth__Authority", auth0Authority)
    .WithEnvironment("Auth__RequireHttpsMetadata", "true")
    .WithEnvironment("Auth__Audience", "https://api.chopchop.local/user-service")
    .WaitFor(sql)
    .WithReference(chopChopDatabase, "ChopChop")
    .WithComputeEnvironment(acaEnvironment)
    .WithExternalHttpEndpoints();

var equipmentApi = builder.AddDotnetProject("equipment", "../Equipment.Api/Equipment.Api.csproj")
    .WithEnvironment("ASPNETCORE_ENVIRONMENT", "Development")
    .WithEnvironment("Auth__Authority", auth0Authority)
    .WithEnvironment("Auth__RequireHttpsMetadata", "true")
    .WithEnvironment("Auth__Audience", "https://api.chopchop.local/equipment")
    .WaitFor(sql)
    .WaitFor(rabbitMq)
    .WithReference(chopChopDatabase, "Equipment")
    .WithEnvironment("Messaging__ConnectionString", rabbitMq.Resource.ConnectionStringExpression)
    .WithComputeEnvironment(acaEnvironment)
    .WithExternalHttpEndpoints();

var aiApi = builder.AddDotnetProject("ai", "../AiRecipeGeneration.Api/AiRecipeGeneration.Api.csproj")
    .WithEnvironment("ASPNETCORE_ENVIRONMENT", "Development")
    .WithEnvironment("Auth__Authority", auth0Authority)
    .WithEnvironment("Auth__RequireHttpsMetadata", "true")
    .WithEnvironment("Auth__Audience", "https://api.chopchop.local/ai-recipe-generation")
    .WaitFor(sql)
    .WaitFor(rabbitMq)
    .WithReference(chopChopDatabase, "ChopChop")
    .WithEnvironment("Messaging__ConnectionString", rabbitMq.Resource.ConnectionStringExpression)
    .WithComputeEnvironment(acaEnvironment)
    .WithExternalHttpEndpoints();

var reviewsApi = builder.AddDotnetProject("reviews", "../InteractiveReview.Api/InteractiveReview.Api.csproj")
    .WithEnvironment("ASPNETCORE_ENVIRONMENT", "Development")
    .WithEnvironment("Auth__Authority", auth0Authority)
    .WithEnvironment("Auth__RequireHttpsMetadata", "true")
    .WithEnvironment("Auth__Audience", "https://api.chopchop.local/interactive-review")
    .WaitFor(sql)
    .WaitFor(rabbitMq)
    .WithReference(chopChopDatabase, "ChopChop")
    .WithEnvironment("Messaging__ConnectionString", rabbitMq.Resource.ConnectionStringExpression)
    .WithComputeEnvironment(acaEnvironment)
    .WithExternalHttpEndpoints();

var mealPlannerApi = builder.AddDotnetProject("meal-planner", "../MealPlanner.Api/MealPlanner.Api.csproj")
    .WithEnvironment("ASPNETCORE_ENVIRONMENT", "Development")
    .WithEnvironment("Auth__Authority", auth0Authority)
    .WithEnvironment("Auth__RequireHttpsMetadata", "true")
    .WithEnvironment("Auth__Audience", "https://api.chopchop.local/meal-planner")
    .WaitFor(sql)
    .WaitFor(rabbitMq)
    .WithReference(chopChopDatabase, "ChopChop")
    .WithEnvironment("RabbitMq__Uri", rabbitMq.Resource.ConnectionStringExpression)
    .WithComputeEnvironment(acaEnvironment)
    .WithExternalHttpEndpoints();

var pantryApi = builder.AddDotnetProject("pantry", "../Pantry.Api/Pantry.Api.csproj")
    .WithEnvironment("ASPNETCORE_ENVIRONMENT", "Development")
    .WithEnvironment("Auth__Authority", auth0Authority)
    .WithEnvironment("Auth__RequireHttpsMetadata", "true")
    .WithEnvironment("Auth__Audience", "https://api.chopchop.local/pantry")
    .WaitFor(sql)
    .WaitFor(rabbitMq)
    .WithReference(chopChopDatabase, "Pantry")
    .WithEnvironment("Messaging__ConnectionString", rabbitMq.Resource.ConnectionStringExpression)
    .WithComputeEnvironment(acaEnvironment)
    .WithExternalHttpEndpoints();

builder.AddViteApp("client", "../ChopChop.Client")
    .WithEnvironment("VITE_RECIPE_MANAGEMENT_API_URL", recipesApi.GetEndpoint("http"))
    .WithEnvironment("VITE_COOKBOOK_API_URL", cookbookApi.GetEndpoint("http"))
    .WithEnvironment("VITE_USER_SERVICE_API_URL", usersApi.GetEndpoint("http"))
    .WithEnvironment("VITE_EQUIPMENT_API_URL", equipmentApi.GetEndpoint("http"))
    .WithEnvironment("VITE_AI_RECIPE_API_URL", aiApi.GetEndpoint("http"))
    .WithEnvironment("VITE_INTERACTIVE_REVIEW_API_URL", reviewsApi.GetEndpoint("http"))
    .WithEnvironment("VITE_MEAL_PLANNER_API_URL", mealPlannerApi.GetEndpoint("http"))
    .WithEnvironment("VITE_PANTRY_API_URL", pantryApi.GetEndpoint("http"))
    .WithComputeEnvironment(acaEnvironment)
    .WithHttpEndpoint(
        port: builder.ExecutionContext.IsPublishMode ? null : 5173,
        targetPort: builder.ExecutionContext.IsPublishMode ? 8080 : 5173,
        isProxied: false)
    .WithExternalHttpEndpoints()
    .PublishAsDockerFile();

builder.Build().Run();
