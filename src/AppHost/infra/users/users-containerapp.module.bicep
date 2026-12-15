@description('The location for the resource(s) to be deployed.')
param location string = resourceGroup().location

param aca_env_outputs_azure_container_apps_environment_default_domain string

param aca_env_outputs_azure_container_apps_environment_id string

param users_containerimage string

param users_containerport string

@secure()
param auth0_domain_value string

@secure()
param sql_password_value string

param aca_env_outputs_azure_container_registry_endpoint string

param aca_env_outputs_azure_container_registry_managed_identity_id string

param aca_env_outputs_volumes_users_0 string

resource users 'Microsoft.App/containerApps@2025-10-02-preview' = {
  name: 'users'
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
      ]
      activeRevisionsMode: 'Single'
      ingress: {
        external: true
        targetPort: int(users_containerport)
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
          image: users_containerimage
          name: 'users'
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
              value: users_containerport
            }
            {
              name: 'ASPNETCORE_ENVIRONMENT'
              value: 'Development'
            }
            {
              name: 'ProfilePictures__RootPath'
              value: '/var/opt/chopchop/profile-pictures'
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
              value: 'https://api.chopchop.local/user-service'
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
          ]
          volumeMounts: [
            {
              volumeName: 'profile-pictures'
              mountPath: '/var/opt/chopchop/profile-pictures'
            }
          ]
        }
      ]
      volumes: [
        {
          name: 'profile-pictures'
          storageType: 'AzureFile'
          storageName: aca_env_outputs_volumes_users_0
          mountOptions: 'uid=1654,gid=1654,dir_mode=0750,file_mode=0640'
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