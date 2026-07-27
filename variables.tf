variable "resource_group_location" {
  type        = string
  default     = "eastus"
  description = "Location of the resource group."
}

variable "resource_group_name_prefix" {
  type        = string
  default     = "rg"
  description = "Prefix of the resource group name that's combined with a random ID so name is unique in your Azure subscription."
}

variable "node_count" {
  type        = number
  description = "The initial quantity of nodes for the node pool."
  default     = 3
}

variable "msi_id" {
  type        = string
  description = "The Managed Service Identity ID. Set this value if you're running this example using Managed Identity as the authentication method."
  default     = null
}

variable "username" {
  type        = string
  description = "The admin username for the new cluster."
  default     = "azureadmin"
}

variable "github_app_id" {
  type    = string
  default = "4409807"
}

variable "github_app_installation_id" {
  type    = string
  default = "149452622"
}

/*variable "github_app_private_key_path" {
  type = string
  #default = "./gh-private-key/arc-aks-runners-pw.2026-07-27.private-key.pem"
}

variable "github_pat" {
  type        = string
  description = "GitHub Personal Access Token with repo/admin:org scope"
  sensitive   = true
}

variable "github_url" {
  type        = string
  description = "Full URL of your GitHub Repo or Org (e.g., https://github.com)"
}*/