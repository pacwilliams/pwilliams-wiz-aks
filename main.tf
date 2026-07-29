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

resource "random_password" "windows_admin" {
  length  = 20
  special = true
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
  oidc_issuer_enabled = true

  identity {
    type = "UserAssigned"
    identity_ids = [
      azurerm_user_assigned_identity.aks_control_plane.id
    ]
  }

  default_node_pool {
    name                        = "agentpool"
    vm_size                     = "Standard_D4s_v7"
    node_count                  = var.node_count
    temporary_name_for_rotation = "tempsys"
  }
  linux_profile {
    admin_username = var.username

    ssh_key {
      key_data = azapi_resource_action.ssh_public_key_gen.output.publicKey
    }
  }
  windows_profile {

    admin_username = "azureuser"

    admin_password = random_password.windows_admin.result

  }
  network_profile {
    network_plugin    = "azure"
    load_balancer_sku = "standard"
  }
}
/*resource "azurerm_kubernetes_cluster_node_pool" "windows" {
  name                  = "wpool"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.k8s.id

  os_type    = "Windows"
  os_sku     = "Windows2022"
  vm_size    = "Standard_D4s_v7"
  node_count = var.node_count

  mode = "User"
}*/
resource "azapi_resource" "windows_v7" {
  type      = "Microsoft.ContainerService/managedClusters/agentPools@2024-05-01"
  name      = "wpool"
  parent_id = azurerm_kubernetes_cluster.k8s.id # Matches your cluster reference

  create_headers = {
    "aks-custom-headers" = "UseWindowsGen2VM=true"
  }

  body = {
    properties = {
      vmSize = "Standard_D2s_v4"
      osType = "Windows"
      osSKU  = "Windows2025"
      count  = var.node_count # Preserves your variable mapping
      mode   = "User"
      type   = "VirtualMachineScaleSets"


    }
  }
}

resource "helm_release" "nginx_ingress" {
  name       = "ingress-nginx"
  repository = "https://kubernetes.github.io/ingress-nginx"
  chart      = "ingress-nginx"
  namespace  = "ingress-nginx"

  create_namespace = true

  depends_on = [
    azurerm_kubernetes_cluster.k8s
  ]
}

resource "helm_release" "arc_controller" {
  name       = "gha-runner-scale-set-controller"
  repository = "oci://ghcr.io/actions/actions-runner-controller-charts"
  chart      = "gha-runner-scale-set-controller"
  namespace  = "arc-system"

  create_namespace = true
}

resource "azurerm_container_registry" "acr" {
  name = substr(
    replace("${random_pet.azurerm_kubernetes_cluster_name.id}acr", "-", ""),
    0,
    50
  )
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location

  sku           = "Standard"
  admin_enabled = true
}

resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.aks_control_plane.principal_id
}

resource "helm_release" "wiz_integration" {
  name       = "wiz-sensor-aks"
  repository = "https://charts.wiz.io"
  chart      = "wiz-kubernetes-integration"
  namespace  = "wiz"

  create_namespace = true

  values = [
    file("${path.module}/wiz-values.yaml")
  ]
}