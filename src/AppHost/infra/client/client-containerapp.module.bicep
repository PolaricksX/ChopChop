param location string = resourceGroup().location
param aca_env_outputs_azure_container_apps_environment_default_domain string
param aca_env_outputs_azure_container_apps_environment_id string
param aca_env_outputs_azure_container_registry_endpoint string
param aca_env_outputs_azure_container_registry_managed_identity_id string
param client_containerimage string
param client_containerport string
@secure()
param auth0_domain_value string
@minLength(1)
param client_auth0_client_id string

var domain = aca_env_outputs_azure_container_apps_environment_default_domain
var settings = {
  VITE_AUTH0_DOMAIN: auth0_domain_value
  VITE_AUTH0_CLIENT_ID: client_auth0_client_id
  VITE_AUTH0_AI_RECIPE_AUDIENCE: 'https://api.chopchop.local/ai-recipe-generation'
  VITE_AUTH0_INTERACTIVE_REVIEW_AUDIENCE: 'https://api.chopchop.local/interactive-review'
  VITE_AUTH0_RECIPE_MANAGEMENT_AUDIENCE: 'https://api.chopchop.local/recipe-management'
  VITE_AUTH0_COOKBOOK_AUDIENCE: 'https://api.chopchop.local/cookbook'
  VITE_AUTH0_MEAL_PLANNER_AUDIENCE: 'https://api.chopchop.local/meal-planner'
  VITE_AUTH0_PANTRY_AUDIENCE: 'https://api.chopchop.local/pantry'
  VITE_AUTH0_EQUIPMENT_AUDIENCE: 'https://api.chopchop.local/equipment'
  VITE_AUTH0_USER_SERVICE_AUDIENCE: 'https://api.chopchop.local/user-service'
  VITE_AI_RECIPE_API_URL: 'https://ai.${domain}'
  VITE_INTERACTIVE_REVIEW_API_URL: 'https://reviews.${domain}'
  VITE_RECIPE_MANAGEMENT_API_URL: 'https://recipes.${domain}'
  VITE_COOKBOOK_API_URL: 'https://cookbook.${domain}'
  VITE_MEAL_PLANNER_API_URL: 'https://meal-planner.${domain}'
  VITE_PANTRY_API_URL: 'https://pantry.${domain}'
  VITE_EQUIPMENT_API_URL: 'https://equipment.${domain}'
  VITE_USER_SERVICE_API_URL: 'https://users.${domain}'
}

resource client 'Microsoft.App/containerApps@2025-07-01' = {
  name: 'client'
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${aca_env_outputs_azure_container_registry_managed_identity_id}': {}
    }
  }
  properties: {
    environmentId: aca_env_outputs_azure_container_apps_environment_id
    configuration: {
      activeRevisionsMode: 'Single'
      ingress: {
        external: true
        targetPort: int(client_containerport)
        transport: 'http'
      }
      registries: [
        {
          server: aca_env_outputs_azure_container_registry_endpoint
          identity: aca_env_outputs_azure_container_registry_managed_identity_id
        }
      ]
    }
    template: {
      containers: [
        {
          name: 'client'
          image: client_containerimage
          env: [for setting in items(settings): {
            name: setting.key
            value: setting.value
          }]
        }
      ]
      scale: {
        minReplicas: 1
      }
    }
  }
}

output AZURE_RESOURCE_CLIENT_ID string = client.id
