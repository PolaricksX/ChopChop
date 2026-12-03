# ChopChop: Aspire & Azure Deployment Roadmap

## Executive Summary

ChopChop has a solid service-oriented foundation but **lacks dedicated Aspire orchestration and Azure deployment infrastructure**. This document outlines the requirements, current state, gaps, and implementation steps to prepare the project for production deployment on Azure with .NET Aspire orchestration.

**Current Status:** Foundation Stage ⚠️  
**Readiness Level:** ~50% complete  
**Estimated Timeline:** 6-10 days for full implementation

---

## Table of Contents

1. [Current State](#current-state)
2. [What's Already in Place](#whats-already-in-place)
3. [What's Missing](#whats-missing)
4. [Implementation Path](#implementation-path)
5. [Priority Blockers](#priority-blockers)
6. [Detailed Steps by Phase](#detailed-steps-by-phase)
7. [Success Criteria](#success-criteria)

---

## Current State

### Architecture Overview

**Services (10+ microservices):**
- User Service
- Meal Planner
- Equipment Service
- Cookbook Service
- Recipe Management
- AI Recipe Generation
- Interactive Review
- Pantry Service
- Plus shared infrastructure (ChopChop.Shared, ChopChop.Client)

**Technology Stack:**
- **.NET 10** with C#, nullable reference types, implicit usings
- **ASP.NET Core** for APIs
- **Entity Framework Core** with SQL Server
- **RabbitMQ** for event messaging
- **Keycloak** for authentication (or Auth0 in production)
- **React** (Vite) for client UI
- **xUnit** for testing

**Deployment Target:** Azure (Container Apps, SQL Database, Service Bus)

---

## What's Already in Place

### ✅ Infrastructure & Orchestration

1. **Docker Compose Setup**
   - `compose.yaml` with SQL Server 2022 and RabbitMQ
   - `docker-compose.yml` for local Keycloak integration
   - Environment configuration via `.env` files
   - Credential management pattern (required env vars with defaults)

2. **Health Checks**
   - Database health checks implemented in services
   - Example: `AddHealthChecks().AddDbContextCheck<UserServiceDbContext>("database")`
   - Anonymous `/health` endpoints configured
   - Rate limit bypass for health checks

3. **Service Launcher**
   - `ChopChop.LocalLauncher` tool orchestrates:
     - SQL Server and RabbitMQ startup
     - Database migrations
     - Starter data seeding
     - All API services
   - Supports `--dry-run` and `--local-auth` modes
   - Automated cleanup and error reporting

### ✅ Service Architecture

1. **Layered Services**
   - Domain layer (pure business logic, invariants)
   - Data layer (EF Core, repositories, migrations)
   - API layer (controllers, endpoints, OpenAPI)
   - Consistent structure across all services

2. **Shared Infrastructure**
   - Centralized build settings (`Directory.Build.props`, `Directory.Packages.props`)
   - `TreatWarningsAsErrors = true` enforced
   - Implicit usings configured
   - Shared authentication patterns in `ChopChop.Shared`

3. **Security Hardening**
   - JWT bearer authentication (Keycloak or Auth0)
   - CORS policy configuration per service
   - Rate limiting with per-user/IP partitioning
   - Security headers middleware
   - X-Correlation-Id for distributed logging
   - Problem details error handling
   - `ApiExceptionHandler` middleware
   - `CorrelationIdMiddleware` for request tracking

4. **API Quality**
   - OpenAPI/Swagger documentation (development-only UI)
   - Problem details error responses (RFC 7807)
   - Idempotency-Key support in CORS headers
   - Compression and security headers
   - Rate limiting configuration per environment

### ✅ Configuration & Secrets

1. **Environment Configuration**
   - `.env.example` with required variables
   - Service-specific connection strings (`ConnectionStrings:ChopChop`, `ConnectionStrings:Equipment`)
   - User secrets support for local development
   - Environment-aware settings in `appsettings.{Environment}.json`

2. **Authentication Configuration**
   - Development authentication mode (Keycloak local)
   - Auth0 configuration for production
   - Scope-based authorization policies
   - Per-service audience configuration

### ✅ Documentation

1. **Architecture Decisions (ADRs)**
   - [ADR 0001](docs/adr/0001-milestone-3-scope.md) — Milestone 3 scope and baseline
   - [ADR 0002](docs/adr/0002-service-architecture.md) — Layered services and owned persistence
   - [ADR 0003](docs/adr/0003-identity-and-client-auth.md) — OIDC bearer validation
   - [ADR 0004](docs/adr/0004-events-and-durable-generation.md) — RabbitMQ events
   - [ADR 0005](docs/adr/0005-azure-openai-provider.md) — Azure OpenAI integration
   - [ADR 0007](docs/adr/0007-user-equipment-service-scope.md) — User Equipment service
   - [ADR 0008](docs/adr/0008-admin-and-pro-chef-roles.md) — Admin and Pro Chef roles

2. **Service Guides**
   - Local development setup
   - Service contracts and configurations
   - API documentation
   - Security threat model and verification

---

## What's Missing

### ❌ .NET Aspire Orchestration

| Item | Current | Required |
|------|---------|----------|
| AppHost project | ❌ None | ✅ `ChopChop.AppHost` |
| Service registration | Manual launcher | Aspire resources |
| Dependency orchestration | Docker Compose | Aspire service definitions |
| Health checks | Per-service only | Aspire-managed orchestration |
| Dashboard | None | Aspire Dashboard for observability |
| Distributed tracing | Correlation-Id only | Full OpenTelemetry integration |
| Service discovery | Hardcoded URLs | Aspire dynamic resolution |

### ❌ Azure Deployment Infrastructure

| Component | Current | Required |
|-----------|---------|----------|
| Container images | ❌ No Dockerfiles | ✅ Multi-stage Dockerfile per service |
| Container registry | None | Azure Container Registry |
| IaC templates | None | Bicep for resource provisioning |
| SQL Database | Local SQL Server | Azure SQL Database (managed) |
| Message broker | Local RabbitMQ | Azure Service Bus |
| Key management | .env files | Azure Key Vault |
| Logging/monitoring | Serilog console | Application Insights |
| CI/CD pipelines | None | GitHub Actions workflows |
| Load balancing | None | Azure Load Balancer or Ingress |
| Secrets management | Environment variables | Key Vault integration |
| Auto-scaling | Manual | ACA built-in auto-scale |

### ❌ Containerization

- No `Dockerfile` for API services
- No `.dockerignore` for build optimization
- No multi-stage builds for size reduction
- No health check commands in container definitions

### ❌ Deployment Automation

- No GitHub Actions workflows for CI/CD
- No automated database migrations in deployment pipeline
- No environment-specific configuration templates
- No blue-green or canary deployment strategies
- No secrets rotation or audit logging

---

## Implementation Path

### Phase 1: .NET Aspire Orchestration (1-2 days)

**Goal:** Establish local orchestration with Aspire for all services and dependencies

**Deliverables:**
- `ChopChop.AppHost` project
- All services registered as Aspire resources
- Local development via `dotnet run` or Aspire CLI
- Dashboard integration for observability
- OpenTelemetry tracing

**Key Files to Create:**
- `tools/ChopChop.AppHost/ChopChop.AppHost.csproj`
- `tools/ChopChop.AppHost/Program.cs`

### Phase 2: Azure Infrastructure (3-5 days)

**Goal:** Define and deploy Azure resources via Infrastructure as Code

**Deliverables:**
- Bicep templates for all resources
- Azure Container Registry setup
- Containerized API images
- GitHub Actions build/push pipeline
- Database migration automation

**Key Files to Create:**
- `infra/azure/main.bicep`
- `infra/azure/services.bicep`
- `infra/azure/database.bicep`
- `infra/azure/messaging.bicep`
- Dockerfile for each API service
- `.github/workflows/deploy-azure.yml`

### Phase 3: Hardening & Observability (2-3 days)

**Goal:** Production-ready deployment with monitoring and auto-recovery

**Deliverables:**
- Application Insights integration
- Health probe optimization for auto-scaling
- Graceful shutdown handling
- Environment-specific configs (dev/staging/prod)
- Database seeding automation

**Key Files to Update:**
- Each `Program.cs` with Application Insights
- Deployment templates with environment variables
- Health check endpoints with startup delays

---

## Priority Blockers

| Item | Impact | Effort | Dependencies |
|------|--------|--------|--------------|
| Create AppHost project | 🔴 **Critical** | Low (2-4 hrs) | None |
| Dockerfile per service | 🔴 **Critical** | Low (2-3 hrs) | None |
| Azure resource templates | 🔴 **Critical** | Medium (8-12 hrs) | AppHost reference |
| GitHub Actions CI/CD | 🟠 **High** | Medium (6-8 hrs) | Dockerfile, registry |
| Key Vault integration | 🟠 **High** | Low (2-3 hrs) | AppHost, CI/CD |
| Application Insights | 🟡 **Medium** | Low (2-3 hrs) | AppHost |
| Database migration automation | 🟡 **Medium** | Low (2-3 hrs) | AppHost |
| Multi-environment configs | 🟡 **Medium** | Low (2-3 hrs) | AppHost |

---

## Detailed Steps by Phase

### Phase 1: .NET Aspire Orchestration

#### Step 1.1: Create AppHost Project
```bash
# Create new Aspire AppHost project
dotnet new aspire-apphost -n ChopChop.AppHost -o tools/ChopChop.AppHost
```

**Resulting structure:**
```
tools/
  ChopChop.AppHost/
    ChopChop.AppHost.csproj
    Program.cs
    appsettings.json
```

#### Step 1.2: Register Database Resources
```csharp
// In Program.cs
var builder = DistributedApplication.CreateBuilder(args);

var sqlPassword = builder.AddParameter("sql-password", secret: true);
var sql = builder.AddSqlServer("sql", password: sqlPassword)
    .AddDatabase("chopchop");

var rabbitmq = builder.AddRabbitMQ("rabbitmq")
    .WithManagementUI();

var keycloak = builder.AddContainer("keycloak", "quay.io/keycloak/keycloak:26.3.2")
    .WithEnvironment("KC_BOOTSTRAP_ADMIN_USERNAME", "admin")
    .WithEnvironment("KC_BOOTSTRAP_ADMIN_PASSWORD", "admin")
    .WithEnvironment("KC_HTTP_ENABLED", "true")
    .WithEnvironment("KC_HOSTNAME_STRICT", "false")
    .WithEndpoint(containerPort: 8080, hostPort: 8080, name: "web");
```

#### Step 1.3: Register Service APIs
```csharp
// Add all API services
builder.AddProject<Projects.UserService_Api>("user-api")
    .WithReference(sql)
    .WithReference(rabbitmq)
    .WithEnvironment("ConnectionStrings__ChopChop", sql.ConnectionStringExpression);

builder.AddProject<Projects.MealPlanner_Api>("mealplanner-api")
    .WithReference(sql)
    .WithReference(rabbitmq)
    .WithEnvironment("ConnectionStrings__ChopChop", sql.ConnectionStringExpression);

// Repeat for all 10+ services
```

#### Step 1.4: Enable Aspire Dashboard
```csharp
// Add to Program.cs before .Build()
builder.AddServiceDefaults();
```

**Configuration in `appsettings.json`:**
```json
{
  "Aspire": {
    "Dashboard": {
      "Enabled": true,
      "GranularConsoleLogging": true
    }
  }
}
```

#### Step 1.5: Add OpenTelemetry Integration
In each service's `Program.cs`:
```csharp
// Add service defaults (includes OpenTelemetry)
builder.AddServiceDefaults();

// Map health checks
app.MapDefaultHealthChecks();
```

**Result:** Services auto-report traces, metrics, and logs to Aspire Dashboard.

---

### Phase 2: Azure Infrastructure & Deployment

#### Step 2.1: Create Dockerfile for Each Service
**Location:** `src/{ServiceName}.Api/Dockerfile`

**Template:**
```dockerfile
# Build stage
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src

COPY ["Directory.Build.props", "."]
COPY ["Directory.Packages.props", "."]
COPY ["src/ChopChop.Shared/", "src/ChopChop.Shared/"]
COPY ["src/UserService.Api/", "src/UserService.Api/"]
COPY ["src/UserService.Data/", "src/UserService.Data/"]
COPY ["src/UserService.Domain/", "src/UserService.Domain/"]

RUN dotnet restore "src/UserService.Api/UserService.Api.csproj"
RUN dotnet build "src/UserService.Api/UserService.Api.csproj" -c Release --no-restore

# Publish stage
FROM build AS publish
RUN dotnet publish "src/UserService.Api/UserService.Api.csproj" \
    -c Release -o /app/publish --no-restore --no-build

# Runtime stage
FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS final
WORKDIR /app

COPY --from=publish /app/publish .

EXPOSE 8080
ENV ASPNETCORE_URLS=http://+:8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:8080/health || exit 1

ENTRYPOINT ["dotnet", "UserService.Api.dll"]
```

**Repeat for all services:**
- UserService.Api
- MealPlanner.Api
- Equipment.Api
- Cookbook.Api
- RecipeManagement.Api
- AiRecipeGeneration.Api
- InteractiveReview.Api
- Pantry.Api

#### Step 2.2: Create Bicep Templates for Azure Resources

**Location:** `infra/azure/`

**File: `main.bicep`** — Orchestrates all resources
```bicep
param location string = resourceGroup().location
param environment string = 'dev'
param appName string = 'chopchop'

// Deploy SQL Database
module sqlDatabase './database.bicep' = {
  name: 'sqlDatabase'
  params: {
    location: location
    environment: environment
    appName: appName
  }
}

// Deploy Service Bus
module serviceBus './messaging.bicep' = {
  name: 'serviceBus'
  params: {
    location: location
    environment: environment
    appName: appName
  }
}

// Deploy Container Registry
module containerRegistry './registry.bicep' = {
  name: 'containerRegistry'
  params: {
    location: location
    environment: environment
    appName: appName
  }
}

// Deploy Container Apps
module containerApps './services.bicep' = {
  name: 'containerApps'
  params: {
    location: location
    environment: environment
    appName: appName
    sqlConnectionString: sqlDatabase.outputs.connectionString
    serviceBusConnectionString: serviceBus.outputs.connectionString
    registryUrl: containerRegistry.outputs.loginServer
  }
}

// Deploy Application Insights
module appInsights './monitoring.bicep' = {
  name: 'appInsights'
  params: {
    location: location
    environment: environment
    appName: appName
  }
}

output containerAppFqdn string = containerApps.outputs.fqdn
output appInsightsInstrumentationKey string = appInsights.outputs.instrumentationKey
```

**File: `database.bicep`** — Azure SQL Database
```bicep
param location string
param environment string
param appName string

resource sqlServer 'Microsoft.Sql/servers@2021-11-01' = {
  name: '${appName}-sql-${environment}'
  location: location
  properties: {
    administratorLogin: 'sqladmin'
    administratorLoginPassword: uniqueString(resourceGroup().id)
    version: '12.0'
  }
}

resource sqlDatabase 'Microsoft.Sql/servers/databases@2021-11-01' = {
  name: 'chopchop'
  parent: sqlServer
  location: location
  sku: {
    name: 'Standard'
    tier: 'Standard'
  }
}

output connectionString string = 'Server=tcp:${sqlServer.properties.fullyQualifiedDomainName},1433;Initial Catalog=chopchop;Persist Security Info=False;User ID=sqladmin;Password=${uniqueString(resourceGroup().id)};MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;'
```

**File: `messaging.bicep`** — Azure Service Bus
```bicep
param location string
param environment string
param appName string

resource serviceBusNamespace 'Microsoft.ServiceBus/namespaces@2021-11-01' = {
  name: '${appName}-sb-${environment}'
  location: location
  sku: {
    name: 'Standard'
  }
}

resource eventsTopic 'Microsoft.ServiceBus/namespaces/topics@2021-11-01' = {
  name: 'events'
  parent: serviceBusNamespace
}

output connectionString string = listKeys('${serviceBusNamespace.id}/AuthorizationRules/RootManageSharedAccessKey', serviceBusNamespace.apiVersion).primaryConnectionString
```

**File: `services.bicep`** — Container Apps
```bicep
param location string
param environment string
param appName string
param sqlConnectionString string
param serviceBusConnectionString string
param registryUrl string

resource containerAppEnvironment 'Microsoft.App/managedEnvironments@2023-04-01-preview' = {
  name: '${appName}-env-${environment}'
  location: location
  properties: {
    appLogsConfiguration: {
      destination: 'appinsights'
      logAnalyticsConfiguration: {
        customerId: 'your-workspace-id'
        sharedKey: 'your-workspace-key'
      }
    }
  }
}

// Deploy each service as Container App
resource userServiceApp 'Microsoft.App/containerApps@2023-04-01-preview' = {
  name: 'user-service'
  location: location
  properties: {
    managedEnvironmentId: containerAppEnvironment.id
    configuration: {
      activeRevisionsMode: 'Single'
      ingress: {
        external: false
        targetPort: 8080
        transport: 'auto'
      }
      registries: [
        {
          server: registryUrl
          identity: 'System'
        }
      ]
    }
    template: {
      containers: [
        {
          image: '${registryUrl}/user-service:latest'
          name: 'user-service'
          env: [
            {
              name: 'ConnectionStrings__ChopChop'
              value: sqlConnectionString
            }
            {
              name: 'MessageBroker__ConnectionString'
              value: serviceBusConnectionString
            }
            {
              name: 'ASPNETCORE_ENVIRONMENT'
              value: environment
            }
          ]
          resources: {
            cpu: '0.25'
            memory: '0.5Gi'
          }
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 10
        rules: [
          {
            name: 'http-scaling'
            http: {
              metadata: {
                concurrentRequests: '100'
              }
            }
          }
        ]
      }
    }
  }
}

output fqdn string = userServiceApp.properties.configuration.ingress.fqdn
```

#### Step 2.3: Create GitHub Actions Workflow for Deployment

**Location:** `.github/workflows/deploy-azure.yml`

```yaml
name: Deploy to Azure

on:
  push:
    branches: [ main ]
  workflow_dispatch:

env:
  REGISTRY: ${{ secrets.AZURE_REGISTRY_URL }}
  AZURE_RG: ${{ secrets.AZURE_RESOURCE_GROUP }}
  AZURE_SUBSCRIPTION: ${{ secrets.AZURE_SUBSCRIPTION_ID }}

jobs:
  build-and-push:
    runs-on: ubuntu-latest
    
    steps:
      - uses: actions/checkout@v4
      
      - name: Set up .NET
        uses: actions/setup-dotnet@v4
        with:
          dotnet-version: '10.0'
      
      - name: Restore dependencies
        run: dotnet restore
      
      - name: Build
        run: dotnet build --configuration Release --no-restore
      
      - name: Run tests
        run: dotnet test --configuration Release --no-build --verbosity normal
      
      - name: Login to Azure Container Registry
        uses: azure/login@v1
        with:
          creds: ${{ secrets.AZURE_CREDENTIALS }}
      
      - name: Build and push Docker images
        run: |
          az acr build --registry ${{ secrets.ACR_NAME }} \
            --image user-service:${{ github.sha }} \
            --file src/UserService.Api/Dockerfile .
          
          # Repeat for all services
          az acr build --registry ${{ secrets.ACR_NAME }} \
            --image mealplanner-service:${{ github.sha }} \
            --file src/MealPlanner.Api/Dockerfile .
  
  deploy-to-azure:
    runs-on: ubuntu-latest
    needs: build-and-push
    
    steps:
      - uses: actions/checkout@v4
      
      - name: Login to Azure
        uses: azure/login@v1
        with:
          creds: ${{ secrets.AZURE_CREDENTIALS }}
      
      - name: Deploy Bicep template
        uses: azure/arm-deploy@v1
        with:
          subscriptionId: ${{ secrets.AZURE_SUBSCRIPTION_ID }}
          resourceGroupName: ${{ env.AZURE_RG }}
          template: ./infra/azure/main.bicep
          parameters: >
            environment=prod
            appName=chopchop
      
      - name: Run database migrations
        run: |
          # Connect to deployed database and run migrations
          dotnet ef database update \
            --project src/UserService.Data \
            --startup-project src/UserService.Api \
            --connection "${{ secrets.DATABASE_CONNECTION_STRING }}"
```

---

### Phase 3: Hardening & Observability

#### Step 3.1: Integrate Application Insights

**Update each service's `Program.cs`:**
```csharp
// After builder.AddServiceDefaults()
builder.Services.AddApplicationInsightsTelemetry();

builder.Services.ConfigureHttpClientDefaults(http =>
{
    http.AddStandardResilienceHandler();
});
```

**Update `appsettings.json`:**
```json
{
  "ApplicationInsights": {
    "InstrumentationKey": "${APPLICATIONINSIGHTS_CONNECTION_STRING}"
  }
}
```

#### Step 3.2: Optimize Health Checks for Auto-Scaling

**Update `Program.cs`:**
```csharp
// Add startup delay for health checks
builder.Services.AddHealthChecks()
    .AddDbContextCheck<UserServiceDbContext>("database", 
        tags: new[] { "ready" })
    .AddCheck("startup", new StartupHealthCheck(), 
        tags: new[] { "live" });

// Map health checks with tags
app.MapHealthChecks("/health/ready", new HealthCheckOptions
{
    Predicate = check => check.Tags.Contains("ready")
});

app.MapHealthChecks("/health/live", new HealthCheckOptions
{
    Predicate = check => check.Tags.Contains("live")
});
```

#### Step 3.3: Add Graceful Shutdown

**Update `Program.cs`:**
```csharp
var app = builder.Build();

// Configure graceful shutdown
app.Lifetime.ApplicationStopping.Register(async () =>
{
    var logger = app.Services.GetRequiredService<ILogger<Program>>();
    logger.LogInformation("Application stopping gracefully...");
    
    // Allow in-flight requests to complete (up to timeout)
    await Task.Delay(TimeSpan.FromSeconds(5));
});

app.Run();
```

#### Step 3.4: Environment-Specific Configuration

**Create `appsettings.prod.json` for each service:**
```json
{
  "Logging": {
    "LogLevel": {
      "Default": "Warning",
      "Microsoft": "Warning"
    }
  },
  "Kestrel": {
    "Limits": {
      "MaxRequestBodySize": 1048576,
      "RequestHeadersTimeout": "00:00:30"
    }
  },
  "Auth": {
    "Authority": "https://your-auth-provider.com",
    "Audience": "https://your-service-prod"
  },
  "RateLimiting": {
    "PermitLimit": 100,
    "WindowMinutes": 1
  }
}
```

#### Step 3.5: Database Migration Automation

**Create migration deployment script:**
```bash
#!/bin/bash
# scripts/migrate-database.sh

set -e

ENVIRONMENT=$1
CONNECTION_STRING=$2

services=(
  "UserService.Data"
  "MealPlanner.Data"
  "Equipment.Data"
  # ... etc
)

for service in "${services[@]}"; do
  echo "Migrating $service..."
  dotnet ef database update \
    --project "src/$service" \
    --startup-project "src/${service%.Data}.Api" \
    --configuration Release \
    --connection "$CONNECTION_STRING" \
    --environment "$ENVIRONMENT"
done

echo "All migrations completed successfully!"
```

**Add to CI/CD pipeline:**
```yaml
- name: Run database migrations
  run: |
    chmod +x scripts/migrate-database.sh
    ./scripts/migrate-database.sh "Production" "${{ secrets.DB_CONNECTION_STRING }}"
```

---

## Success Criteria

### Phase 1 Completion ✅
- [ ] `ChopChop.AppHost` project created
- [ ] All 10+ services registered with Aspire
- [ ] SQL Server and RabbitMQ running in Aspire orchestration
- [ ] Aspire Dashboard accessible and showing all services
- [ ] All services start with `dotnet run --project tools/ChopChop.AppHost`
- [ ] OpenTelemetry traces visible in dashboard

### Phase 2 Completion ✅
- [ ] Dockerfile created and tested for each API service
- [ ] All Bicep templates validate without errors
- [ ] Azure resources provisioned successfully
- [ ] Container images built and pushed to ACR
- [ ] GitHub Actions workflow triggers on push
- [ ] Database migrations run automatically on deployment
- [ ] All services accessible via their Azure Container App endpoints

### Phase 3 Completion ✅
- [ ] Application Insights receives traces from all services
- [ ] Health checks respond correctly (`/health/ready`, `/health/live`)
- [ ] Auto-scaling rules work (services scale based on HTTP concurrency)
- [ ] Graceful shutdown works (5-second drain for in-flight requests)
- [ ] Environment-specific configurations applied correctly
- [ ] Load testing confirms production readiness
- [ ] Disaster recovery plan documented (backups, failover)

---

## Next Steps

1. **Assign Phase 1** to backend/DevOps team → Create AppHost
2. **Review Aspire orchestration** locally with team
3. **Assign Phase 2** → Create Bicep templates + CI/CD
4. **Test in staging** → Run full deployment pipeline
5. **Assign Phase 3** → Production hardening and monitoring
6. **Go live** → Blue-green deployment to production

---

## References

- [.NET Aspire Official Documentation](https://learn.microsoft.com/en-us/dotnet/aspire/get-started/aspire-overview)
- [Azure Bicep Documentation](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/overview)
- [Azure Container Apps](https://learn.microsoft.com/en-us/azure/container-apps/)
- [GitHub Actions for Azure](https://github.com/marketplace?type=actions&query=azure)
- [OpenTelemetry .NET](https://opentelemetry.io/docs/languages/net/)
- [ChopChop ADRs](docs/adr/)
- [Local Development Guide](docs/local-development.md)

---

**Last Updated:** November 30, 2026  
**Status:** Roadmap Created  
**Next Review:** After Phase 1 completion
