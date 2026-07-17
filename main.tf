# Generate random resource group name
resource "random_pet" "rg_name" {
  prefix = var.resource_group_name_prefix
}

resource "azurerm_resource_group" "rg" {
  location = var.resource_group_location
  name     = random_pet.rg_name.id
}

resource "random_pet" "azurerm_kubernetes_cluster_name" {
  prefix = "cluster"
}

resource "random_pet" "azurerm_kubernetes_cluster_dns_prefix" {
  prefix = "dns"
}

resource "azurerm_user_assigned_identity" "aks_control_plane" {
  name                = "aks-control-plane-mi"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_kubernetes_cluster" "k8s" {
  location            = azurerm_resource_group.rg.location
  name                = random_pet.azurerm_kubernetes_cluster_name.id
  resource_group_name = azurerm_resource_group.rg.name
  dns_prefix          = random_pet.azurerm_kubernetes_cluster_dns_prefix.id
  oidc_issuer_enabled = false

  identity {
    type = "UserAssigned"
    identity_ids = [
                   azurerm_user_assigned_identity.aks_control_plane.id
            ]
  }

  default_node_pool {
    name       = "agentpool"
    vm_size    = "Standard_D2_v4"
    node_count = var.node_count
  }
  linux_profile {
    admin_username = var.username

    ssh_key {
      key_data = azapi_resource_action.ssh_public_key_gen.output.publicKey
    }
  }
  network_profile {
    network_plugin    = "kubenet"
    load_balancer_sku = "standard"
  }
}

module "wiz_azure_outpost" {
  source = "https://wizio-public.s3.amazonaws.com/deployment-v3/azure/terraform/2635/wiz-azure-outpost-automated-terraform-module.zip"
  azure_tenant_id                        = "c76e6a8f-b1ba-44c4-a73f-8928b943f202"
  azure_subscription_id                  = "7c39bb3f-0249-4bc3-be8d-f51a04954c4a"
  
  wiz_application_keyvault_name          = "wiz-kv"
  create_wiz_application_keyvault        = false
  wiz_global_orchestrator_rg_name        = "wiz-orchestrator-global-outpost-rg"
  wiz_global_orchestrator_rg_region      = "eastus"
  
  enable_data_scanning                   = false
  use_worker_managed_identity              = true
  wiz_da_orchestrator_wiz_managed_app_id = "67feb174-f36c-4d35-8c04-7ea6f32ac82d"
  
  # The following defaults can be changed if you need different names or if you have an existing deployment on the same account
  wiz_custom_orch_disk_manager_worker_role_name = "WizOrchestratorDiskmanagerWorkerRolePacianWilliams"
  wiz_custom_orchestrator_role_name = "WizOrchestratorRolePacianWilliams"
  wiz_custom_data_scanning_role_name = "WizOrchestratorDataScanningRolePacianWilliams"
  wiz_custom_data_scanning_copy_role_name = "WizDataCopyCustomRolePacianWilliams"
  wiz_custom_disk_copy_role_name = "WizDiskCopyCustomRolePacianWilliams"
}

output "wiz_module_outputs" {
  sensitive = true
  value = {
    azure_tenant_id                               = module.wiz_azure_outpost.azure_tenant_id
    azure_subscription_id                         = module.wiz_azure_outpost.azure_subscription_id
    wiz_da_orch_app_name                          = module.wiz_azure_outpost.wiz_da_orch_app_name
    wiz_da_orchestrator_client_id                 = module.wiz_azure_outpost.wiz_da_orchestrator_client_id
    wiz_da_control_plane_managed_identity_id      = module.wiz_azure_outpost.wiz_da_control_plane_managed_identity_id
    wiz_da_worker_app_name                        = module.wiz_azure_outpost.wiz_da_worker_app_name
    wiz_da_worker_client_id                       = module.wiz_azure_outpost.wiz_da_worker_client_id
    wiz_da_worker_managed_identity_id             = module.wiz_azure_outpost.wiz_da_worker_managed_identity_id
    wiz_da_worker_managed_identity_client_id      = module.wiz_azure_outpost.wiz_da_worker_managed_identity_client_id
    wiz_da_scanner_app_name                       = module.wiz_azure_outpost.wiz_da_scanner_app_name
    wiz_da_scanner_client_id                      = module.wiz_azure_outpost.wiz_da_scanner_client_id
    wiz_resource_group_name                       = module.wiz_azure_outpost.wiz_resource_group_name
    wiz_application_keyvault_name                 = module.wiz_azure_outpost.wiz_application_keyvault_name
  }
}