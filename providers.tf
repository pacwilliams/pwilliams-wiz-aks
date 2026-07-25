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
      version = "~>1.5"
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
  }
}

provider "azurerm" {
  features {}
}

provider "wiz-v2" {
  client_id     = "lpx2ocph65a3xosodtuulfno2be7yxof6nivfqupbsv4btvnc7hxg"
  client_secret = "LRNwm3eYlHhObMsc9NUdrBXO2cls5dy0Eu4gB8W2JIsALWxVIUYnGLYQB6x4kmUi"

}