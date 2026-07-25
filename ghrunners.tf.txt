locals {
  location = "East US"
  prefix   = "gh-dual-runner"
}

resource "azurerm_resource_group" "gh-rg" {
  name     = "${local.prefix}-rg"
  location = var.resource_group_location
}

# Network Infrastructure
resource "azurerm_virtual_network" "vnet" {
  name                = "${local.prefix}-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.gh-rg.location
  resource_group_name = azurerm_resource_group.gh-rg.name
}

resource "azurerm_subnet" "subnet" {
  name                 = "${local.prefix}-subnet"
  resource_group_name  = azurerm_resource_group.gh-rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# Admin Password for VMs
resource "random_password" "password" {
  length           = 16
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

#=========================================================
# 1. LINUX RUNNER SCALE SET
#=========================================================
resource "azurerm_linux_virtual_machine_scale_set" "linux_runner" {
  name                            = "${local.prefix}-linux-vmss"
  resource_group_name             = azurerm_resource_group.gh-rg.name
  location                        = azurerm_resource_group.gh-rg.location
  sku                             = "Standard_D2_v4"
  instances                       = 2
  admin_username                  = "runneradmin"
  admin_password                  = random_password.password.result
  disable_password_authentication = false

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  os_disk {
    storage_account_type = "Standard_LRS"
    caching              = "ReadWrite"
  }

  network_interface {
    name    = "linux-nic"
    primary = true

    ip_configuration {
      name      = "internal"
      primary   = true
      subnet_id = azurerm_subnet.subnet.id
    }
  }

  # Startup script to download and register GitHub Runner
  extension {
    name                 = "LinuxRunnerSetup"
    publisher            = "Microsoft.Azure.Extensions"
    type                 = "CustomScript"
    type_handler_version = "2.1"
    settings = jsonencode({
      fileUris = [
        "https://cs21003200578e82272.blob.core.windows.net/scripts/install-runner.sh?se=2026-12-31T23%3A59Z&sp=r&spr=https&sv=2022-11-02&sr=b&sig=v6abwDpKuZGSgA%2Fa2MPbUt6irfI7NYHhke9D%2BhydWvM%3D"
      ]

      commandToExecute = "bash install-runner.sh '${var.github_url}' '${var.github_pat}'"
    })
  }
}

#=========================================================
# 2. WINDOWS RUNNER SCALE SET
#=========================================================
resource "azurerm_windows_virtual_machine_scale_set" "windows_runner" {
  name                = "gh-win"
  resource_group_name = azurerm_resource_group.gh-rg.name
  location            = azurerm_resource_group.gh-rg.location
  sku                 = "Standard_D2_v4"
  instances           = 2
  admin_username      = "runneradmin"
  admin_password      = random_password.password.result

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-datacenter-azure-edition"
    version   = "latest"
  }

  os_disk {
    storage_account_type = "Standard_LRS"
    caching              = "ReadWrite"
  }

  network_interface {
    name    = "windows-nic"
    primary = true

    ip_configuration {
      name      = "internal"
      primary   = true
      subnet_id = azurerm_subnet.subnet.id
    }
  }

  # PowerShell Script to download and register GitHub Runner
  extension {
    name                 = "WindowsRunnerSetup"
    publisher            = "Microsoft.Compute"
    type                 = "CustomScriptExtension"
    type_handler_version = "1.10"
    settings = jsonencode({
      fileUris = [
        "https://cs21003200578e82272.blob.core.windows.net/scripts/install-runner.ps1?se=2026-12-31T23%3A59Z&sp=r&spr=https&sv=2022-11-02&sr=b&sig=oVoSel4TJu4878fXP2ozxeGHOl76M22sGvidO9vW6DU%3D"
      ]

      commandToExecute = "powershell -ExecutionPolicy Bypass -File install-runner.ps1 -GitHubUrl '${var.github_url}' -RunnerToken '${var.github_pat}'"
    })
  }
}

# Create the Network Security Group
# resource "azurerm_network_security_group" "runner_nsg" {
#   name                = "${local.prefix}-nsg"
#   location            = azurerm_resource_group.gh-rg.location
#   resource_group_name = azurerm_resource_group.gh-rg.name

#   # Rule 1: Allow DNS for domain name resolution (Crucial for runner registration)
#   security_rule {
#     name                       = "Allow-DNS-Outbound"
#     priority                   = 100
#     direction                  = "Outbound"
#     access                     = "Allow"
#     protocol                   = "Udp"
#     source_port_range          = "*"
#     destination_port_range     = "53"
#     source_address_prefix      = "VirtualNetwork"
#     destination_address_prefix = "Internet"
#   }

#   # Rule 2: Allow HTTPS communication to Azure endpoints (IMDS, storage, and Entra ID)
#   security_rule {
#     name                       = "Allow-AzureCloud-Outbound"
#     priority                   = 110
#     direction                  = "Outbound"
#     access                     = "Allow"
#     protocol                   = "Tcp"
#     source_port_range          = "*"
#     destination_port_range     = "443"
#     source_address_prefix      = "VirtualNetwork"
#     destination_address_prefix = "AzureCloud"
#   }

#   # Rule 3: Allow Outbound HTTPS traffic to GitHub Services
#   security_rule {
#     name                       = "Allow-GitHub-Outbound"
#     priority                   = 120
#     direction                  = "Outbound"
#     access                     = "Allow"
#     protocol                   = "Tcp"
#     source_port_range          = "*"
#     destination_port_range     = "443"
#     source_address_prefix      = "VirtualNetwork"
#     destination_address_prefix = "Internet" # Relies on the host OS resolving specific domains
#   }

#   # Rule 4: Deny EVERYTHING else going to the Internet
# #   security_rule {
# #     name                       = "Deny-All-Internet-Outbound"
# #     priority                   = 1000
# #     direction                  = "Outbound"
# #     access                     = "Deny"
# #     protocol                   = "*"
# #     source_port_range          = "*"
# #     destination_port_range     = "*"
# #     source_address_prefix      = "VirtualNetwork"
# #     destination_address_prefix = "Internet"
# #   }
# }

# # Associate the NSG to the VMSS Subnet
# resource "azurerm_subnet_network_security_group_association" "subnet_assoc" {
#   subnet_id                 = azurerm_subnet.subnet.id
#   network_security_group_id = azurerm_network_security_group.runner_nsg.id
# }
