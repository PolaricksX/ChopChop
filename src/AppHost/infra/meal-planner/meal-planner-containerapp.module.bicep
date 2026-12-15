@description('The location for the resource(s) to be deployed.')
param location string = resourceGroup().location

param aca_env_outputs_azure_container_apps_environment_default_domain string

param aca_env_outputs_azure_container_apps_environment_id string

param meal_planner_containerimage string

param meal_planner_containerport string

@secure()
param auth0_domain_value string

@secure()
param sql_password_value string

@secure()
param rabbitmq_password_value string

param aca_env_outputs_azure_container_registry_endpoint string

param aca_env_outputs_azure_container_registry_managed_identity_id string

resource meal_planner 'Microsoft.App/containerApps@2025-10-02-preview' = {
  name: 'meal-planner'
  location: location
  properties: {
    configuration: {
      secrets: [
        {
          name: 'auth--authority'
          value: 'https://${auth0_domain_value}/'
        }
        {
          name: 'connectionstrings--chopchop'
          value: 'Server=sql,14330;User ID=sa;Password=${sql_password_value};TrustServerCertificate=true;Initial Catalog=ChopChop'
        }
        {
          name: 'chopchop-password'
          value: sql_password_value
        }
        {
          name: 'chopchop-uri'
          value: 'mssql://sa:${uriComponent(sql_password_value)}@sql:14330/ChopChop'
        }
        {
          name: 'rabbitmq--uri'
          value: 'amqp://guest:${uriComponent(rabbitmq_password_value)}@rabbitmq:5672'
        }
      ]
      activeRevisionsMode: 'Single'
      ingress: {
        external: true
        targetPort: int(meal_planner_containerport)
        transport: 'http'
      }
      registries: [
        {
          server: aca_env_outputs_azure_container_registry_endpoint
          identity: aca_env_outputs_azure_container_registry_managed_identity_id
        }
      ]
      runtime: {
        dotnet: {
          autoConfigureDataProtection: true
        }
      }
    }
    environmentId: aca_env_outputs_azure_container_apps_environment_id
    template: {
      containers: [
        {
          image: meal_planner_containerimage
          name: 'meal-planner'
          env: [
            {
              name: 'Cors__AllowedOrigins__0'
              value: 'https://client.${aca_env_outputs_azure_container_apps_environment_default_domain}'
            }
            {
              name: 'OTEL_DOTNET_EXPERIMENTAL_OTLP_RETRY'
              value: 'in_memory'
            }
            {
              name: 'ASPNETCORE_FORWARDEDHEADERS_ENABLED'
              value: 'true'
            }
            {
              name: 'HTTP_PORTS'
              value: meal_planner_containerport
            }
            {
              name: 'ASPNETCORE_ENVIRONMENT'
              value: 'Development'
            }
            {
              name: 'Auth__Authority'
              secretRef: 'auth--authority'
            }
            {
              name: 'Auth__RequireHttpsMetadata'
              value: 'true'
            }
            {
              name: 'Auth__Audience'
              value: 'https://api.chopchop.local/meal-planner'
            }
            {
              name: 'ConnectionStrings__ChopChop'
              secretRef: 'connectionstrings--chopchop'
            }
            {
              name: 'CHOPCHOP_HOST'
              value: 'sql'
            }
            {
              name: 'CHOPCHOP_PORT'
              value: '14330'
            }
            {
              name: 'CHOPCHOP_USERNAME'
              value: 'sa'
            }
            {
              name: 'CHOPCHOP_PASSWORD'
              secretRef: 'chopchop-password'
            }
            {
              name: 'CHOPCHOP_URI'
              secretRef: 'chopchop-uri'
            }
            {
              name: 'CHOPCHOP_JDBCCONNECTIONSTRING'
              value: 'jdbc:sqlserver://sql:14330;databaseName=ChopChop;trustServerCertificate=true'
            }
            {
              name: 'CHOPCHOP_DATABASENAME'
              value: 'ChopChop'
            }
            {
              name: 'RabbitMq__Uri'
              secretRef: 'rabbitmq--uri'
            }
          ]
        }
      ]
      scale: {
        minReplicas: 1
      }
    }
  }
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${aca_env_outputs_azure_container_registry_managed_identity_id}': { }
    }
  }
}