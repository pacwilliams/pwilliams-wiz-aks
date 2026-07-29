module "wiz_azure_outpost" {
  source                = "https://wizio-public.s3.amazonaws.com/deployment-v3/azure/terraform/2635/wiz-azure-outpost-automated-terraform-module.zip"
  azure_tenant_id       = "c76e6a8f-b1ba-44c4-a73f-8928b943f202"
  azure_subscription_id = "7c39bb3f-0249-4bc3-be8d-f51a04954c4a"

  wiz_application_keyvault_name     = "wiz-kv-pacian"
  create_wiz_application_keyvault   = false
  wiz_global_orchestrator_rg_name   = "wiz-orchestrator-global-outpost-rg"
  wiz_global_orchestrator_rg_region = "eastus"

  enable_data_scanning                   = false
  use_worker_managed_identity            = true
  wiz_da_orchestrator_wiz_managed_app_id = "67feb174-f36c-4d35-8c04-7ea6f32ac82d"

  # The following defaults can be changed if you need different names or if you have an existing deployment on the same account
  wiz_custom_orch_disk_manager_worker_role_name = "WizOrchestratorDiskmanagerWorkerRolePacianWilliams"
  wiz_custom_orchestrator_role_name             = "WizOrchestratorRolePacianWilliams"
  wiz_custom_data_scanning_role_name            = "WizOrchestratorDataScanningRolePacianWilliams"
  wiz_custom_data_scanning_copy_role_name       = "WizDataCopyCustomRolePacianWilliams"
  wiz_custom_disk_copy_role_name                = "WizDiskCopyCustomRolePacianWilliams"
}

output "wiz_module_outputs" {
  sensitive = true
  value = {
    azure_tenant_id                          = module.wiz_azure_outpost.azure_tenant_id
    azure_subscription_id                    = module.wiz_azure_outpost.azure_subscription_id
    wiz_da_orch_app_name                     = module.wiz_azure_outpost.wiz_da_orch_app_name
    wiz_da_orchestrator_client_id            = module.wiz_azure_outpost.wiz_da_orchestrator_client_id
    wiz_da_control_plane_managed_identity_id = module.wiz_azure_outpost.wiz_da_control_plane_managed_identity_id
    wiz_da_worker_app_name                   = module.wiz_azure_outpost.wiz_da_worker_app_name
    wiz_da_worker_client_id                  = module.wiz_azure_outpost.wiz_da_worker_client_id
    wiz_da_worker_managed_identity_id        = module.wiz_azure_outpost.wiz_da_worker_managed_identity_id
    wiz_da_worker_managed_identity_client_id = module.wiz_azure_outpost.wiz_da_worker_managed_identity_client_id
    wiz_da_scanner_app_name                  = module.wiz_azure_outpost.wiz_da_scanner_app_name
    wiz_da_scanner_client_id                 = module.wiz_azure_outpost.wiz_da_scanner_client_id
    wiz_resource_group_name                  = module.wiz_azure_outpost.wiz_resource_group_name
    wiz_application_keyvault_name            = module.wiz_azure_outpost.wiz_application_keyvault_name
  }
}

resource "wiz-v2_outpost" "azure" {
  name                    = "pacian-williams-azure-prod-outpost"
  service_type            = "AZURE"
  use_wiz_service_account = true
  allowed_regions         = ["eastus"]

  config = {
    outpost_azure_config = {
      tenant_id                  = module.wiz_azure_outpost.azure_tenant_id
      subscription_id            = module.wiz_azure_outpost.azure_subscription_id
      global_resource_group_name = module.wiz_azure_outpost.wiz_resource_group_name
      worker_id                  = module.wiz_azure_outpost.wiz_da_worker_managed_identity_id
      worker_client_id           = module.wiz_azure_outpost.wiz_da_worker_managed_identity_client_id
      control_plane_id           = module.wiz_azure_outpost.wiz_da_control_plane_managed_identity_id
      scanner_app_id             = module.wiz_azure_outpost.wiz_da_scanner_client_id
      application_key_vault_name = module.wiz_azure_outpost.wiz_application_keyvault_name
      outpost_connector          = module.wiz_azure_outpost_connector

      orchestrator_config = {
        managed_identity_enabled = true

      }
    }
  }
}

module "wiz_azure_outpost_connector" {
  source = "https://wizio-public.s3.amazonaws.com/deployment-v3/azure/terraform/2635/wiz-azure-outpost-connector-terraform-module.zip"

  azure_management_group_id = ""
  azure_subscription_id     = "7c39bb3f-0249-4bc3-be8d-f51a04954c4a"

  wiz_app_id                 = "67feb174-f36c-4d35-8c04-7ea6f32ac82d"
  wiz_da_scanner_app_id      = "e454827f-d276-4b50-a2ea-58f3f5d522ea"
  enable_data_scanning       = true
  enable_serverless_scanning = false
  enable_shadow_data         = true
  enable_openai_scanning     = true
  enable_entra_id_scanning   = false

  use_existing_service_principal    = true                                   # set to true if entra app has been pre-provisioned
  wiz_app_object_id                 = "ab9ad6a0-61e6-46a8-9b75-078873dbfce0" # OBJECT ID **required if set to true above
  wiz_disk_analyzer_role_name       = "WizDiskAnalyzerRolePacian2"
  wiz_custom_role_name              = "WizCustomRolePacian2"
  wiz_data_scanning_role_name       = "WizDataScanningRolePacian"
  wiz_serverless_scanning_role_name = "WizServerlessScanningRolePacian"
}

