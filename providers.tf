terraform {
  required_version = ">=1.0"
  backend "azurerm" {
    resource_group_name  = "cloud-shell-storage-eastus"
    storage_account_name = "cs21003200578e82272"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
  }
  required_providers {
    azapi = {
      source  = "azure/azapi"
      version = "~>2.11"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~>3.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "0.10.0"
    }
    wiz-v2 = {
      source = "tf.app.wiz.io/wizsec/wiz-v2"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }

  }

}


provider "azurerm" {
  features {}
}

provider "wiz-v2" {
  client_id     = "lpx2ocph65a3xosodtuulfno2be7yxof6nivfqupbsv4btvnc7hxg"
  client_secret = "LRNwm3eYlHhObMsc9NUdrBXO2cls5dy0Eu4gB8W2JIsALWxVIUYnGLYQB6x4kmUi"

}

provider "kubernetes" {
  host                   = azurerm_kubernetes_cluster.k8s.kube_config[0].host
  client_certificate     = base64decode(azurerm_kubernetes_cluster.k8s.kube_config[0].client_certificate)
  client_key             = base64decode(azurerm_kubernetes_cluster.k8s.kube_config[0].client_key)
  cluster_ca_certificate = base64decode(azurerm_kubernetes_cluster.k8s.kube_config[0].cluster_ca_certificate)
}

provider "helm" {
  kubernetes = {
    host                   = azurerm_kubernetes_cluster.k8s.kube_config[0].host
    client_certificate     = base64decode(azurerm_kubernetes_cluster.k8s.kube_config[0].client_certificate)
    client_key             = base64decode(azurerm_kubernetes_cluster.k8s.kube_config[0].client_key)
    cluster_ca_certificate = base64decode(azurerm_kubernetes_cluster.k8s.kube_config[0].cluster_ca_certificate)
  }
}
