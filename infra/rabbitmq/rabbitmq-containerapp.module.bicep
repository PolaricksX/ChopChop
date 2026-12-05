@description('The location for the resource(s) to be deployed.')
param location string = resourceGroup().location

param aca_env_outputs_azure_container_apps_environment_default_domain string

param aca_env_outputs_azure_container_apps_environment_id string

@secure()
param rabbitmq_password_value string

param aca_env_outputs_volumes_rabbitmq_0 string

resource rabbitmq 'Microsoft.App/containerApps@2025-07-01' = {
  name: 'rabbitmq'
  location: location
  properties: {
    configuration: {
      secrets: [
        {
          name: 'rabbitmq-default-pass'
          value: rabbitmq_password_value
        }
      ]
      activeRevisionsMode: 'Single'
      ingress: {
        external: false
        targetPort: 5672
        transport: 'tcp'
      }
    }
    environmentId: aca_env_outputs_azure_container_apps_environment_id
    template: {
      containers: [
        {
          image: 'docker.io/library/rabbitmq:4.4'
          name: 'rabbitmq'
          env: [
            {
              name: 'RABBITMQ_DEFAULT_USER'
              value: 'guest'
            }
            {
              name: 'RABBITMQ_DEFAULT_PASS'
              secretRef: 'rabbitmq-default-pass'
            }
          ]
          volumeMounts: [
            {
              volumeName: 'v0'
              mountPath: '/var/lib/rabbitmq'
            }
          ]
        }
      ]
      scale: {
        minReplicas: 1
      }
      volumes: [
        {
          name: 'v0'
          storageType: 'AzureFile'
          storageName: aca_env_outputs_volumes_rabbitmq_0
        }
      ]
    }
  }
}