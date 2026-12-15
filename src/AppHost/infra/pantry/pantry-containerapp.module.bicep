@description('The location for the resource(s) to be deployed.')
param location string = resourceGroup().location

param aca_env_outputs_azure_container_apps_environment_default_domain string

param aca_env_outputs_azure_container_apps_environment_id string

param pantry_containerimage string

param pantry_containerport string

@secure()
param auth0_domain_value string

@secure()
param sql_password_value string

@secure()
param rabbitmq_password_value string

param aca_env_outputs_azure_container_registry_endpoint string

param aca_env_outputs_azure_container_registry_managed_identity_id string

resource pantry 'Microsoft.App/containerApps@2025-10-02-preview' = {
  name: 'pantry'
  location: location
  properties: {
    configuration: {
      secrets: [
        {
          name: 'auth--authority'
          value: 'https://${auth0_domain_value}/'
        }
        {
          name: 'connectionstrings--pantry'
          value: 'Server=sql,14330;User ID=sa;Password=${sql_password_value};TrustServerCertificate=true;Initial Catalog=ChopChop'
        }
        {
          name: 'pantry-password'
          value: sql_password_value
        }
        {
          name: 'pantry-uri'
          value: 'mssql://sa:${uriComponent(sql_password_value)}@sql:14330/ChopChop'
        }
        {
          name: 'messaging--connectionstring'
          value: 'amqp://guest:${uriComponent(rabbitmq_password_value)}@rabbitmq:5672'
        }
      ]
      activeRevisionsMode: 'Single'
      ingress: {
        external: true
        targetPort: int(pantry_containerport)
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
          image: pantry_containerimage
          name: 'pantry'
          env: [
            {
              name: 'Client__Url'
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
              value: pantry_containerport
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
              value: 'https://api.chopchop.local/pantry'
            }
            {
              name: 'ConnectionStrings__Pantry'
              secretRef: 'connectionstrings--pantry'
            }
            {
              name: 'PANTRY_HOST'
              value: 'sql'
            }
            {
              name: 'PANTRY_PORT'
              value: '14330'
            }
            {
              name: 'PANTRY_USERNAME'
              value: 'sa'
            }
            {
              name: 'PANTRY_PASSWORD'
              secretRef: 'pantry-password'
            }
            {
              name: 'PANTRY_URI'
              secretRef: 'pantry-uri'
            }
            {
              name: 'PANTRY_JDBCCONNECTIONSTRING'
              value: 'jdbc:sqlserver://sql:14330;databaseName=ChopChop;trustServerCertificate=true'
            }
            {
              name: 'PANTRY_DATABASENAME'
              value: 'ChopChop'
            }
            {
              name: 'Messaging__ConnectionString'
              secretRef: 'messaging--connectionstring'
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