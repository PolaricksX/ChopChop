@description('The location for the resource(s) to be deployed.')
param location string = resourceGroup().location

param aca_env_outputs_azure_container_apps_environment_default_domain string

param aca_env_outputs_azure_container_apps_environment_id string

param equipment_containerimage string

param equipment_containerport string

@secure()
param auth0_domain_value string

@secure()
param sql_password_value string

@secure()
param rabbitmq_password_value string

param aca_env_outputs_azure_container_registry_endpoint string

param aca_env_outputs_azure_container_registry_managed_identity_id string

resource equipment 'Microsoft.App/containerApps@2025-10-02-preview' = {
  name: 'equipment'
  location: location
  properties: {
    configuration: {
      secrets: [
        {
          name: 'auth--authority'
          value: 'https://${auth0_domain_value}/'
        }
        {
          name: 'connectionstrings--equipment'
          value: 'Server=sql,14330;User ID=sa;Password=${sql_password_value};TrustServerCertificate=true;Initial Catalog=ChopChop'
        }
        {
          name: 'equipment-password'
          value: sql_password_value
        }
        {
          name: 'equipment-uri'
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
        targetPort: int(equipment_containerport)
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
          image: equipment_containerimage
          name: 'equipment'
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
              value: equipment_containerport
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
              value: 'https://api.chopchop.local/equipment'
            }
            {
              name: 'ConnectionStrings__Equipment'
              secretRef: 'connectionstrings--equipment'
            }
            {
              name: 'EQUIPMENT_HOST'
              value: 'sql'
            }
            {
              name: 'EQUIPMENT_PORT'
              value: '14330'
            }
            {
              name: 'EQUIPMENT_USERNAME'
              value: 'sa'
            }
            {
              name: 'EQUIPMENT_PASSWORD'
              secretRef: 'equipment-password'
            }
            {
              name: 'EQUIPMENT_URI'
              secretRef: 'equipment-uri'
            }
            {
              name: 'EQUIPMENT_JDBCCONNECTIONSTRING'
              value: 'jdbc:sqlserver://sql:14330;databaseName=ChopChop;trustServerCertificate=true'
            }
            {
              name: 'EQUIPMENT_DATABASENAME'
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