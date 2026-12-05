using './rabbitmq-containerapp.module.bicep'

param aca_env_outputs_azure_container_apps_environment_default_domain = '{{ .Env.ACA_ENV_AZURE_CONTAINER_APPS_ENVIRONMENT_DEFAULT_DOMAIN }}'
param aca_env_outputs_azure_container_apps_environment_id = '{{ .Env.ACA_ENV_AZURE_CONTAINER_APPS_ENVIRONMENT_ID }}'
param aca_env_outputs_volumes_rabbitmq_0 = '{{ .Env.ACA_ENV_VOLUMES_RABBITMQ_0 }}'
param rabbitmq_password_value = '{{ securedParameter "rabbitmq_password" }}'
