locals {
  subscription_id = "bcb9708b-4fca-458e-a365-3980d836f66f"

  project_name = "fhooe-aidlc"
  environment  = "dev"
  location     = "italynorth"

  # ACR names are globally unique across Azure; set a personal suffix
  # (lowercase alphanumeric) if fhooe-aidlc-dev-acr is already taken.
  acr_name_suffix = "mdf"

  # Must be offered to the subscription in `location` (az vm list-skus) and fit the
  # regional vCPU quota (az vm list-usage): (max_count + 1 surge node) * vCPUs.
  aks_node_vm_size   = "Standard_D2s_v6"
  aks_node_min_count = 2
  aks_node_max_count = 3

  # initially defined to ACONET network ranges
  ingress_allowed_ips = [
    "78.104.0.0/16",
    "185.154.40.0/22",
    "193.170.0.0/15",
  ]

  # initially defined to ACONET network ranges
  api_server_authorized_ips = [
    "78.104.0.0/16",
    "185.154.40.0/22",
    "193.170.0.0/15",
  ]

  # TODO: change to valid email address
  alert_email_address = "platform@example.com"

  # TODO: enter object user ids
  # Entra ID object IDs of the users who may administer the AKS cluster with kubectl
  # (role: Azure Kubernetes Service RBAC Cluster Admin). Find yours with:
  #   az ad signed-in-user show --query id -o tsv
  aks_cluster_admin_object_ids = ["f84d025f-51ae-4184-85d2-8c9acda4d1fc"]

  tags = {
    project     = local.project_name
    environment = local.environment
    managed_by  = "terraform"
  }
}

data "azurerm_client_config" "current" {}

data "azurerm_resource_group" "main" {
  name = "${local.project_name}-${local.environment}-rg"
}

data "azurerm_log_analytics_workspace" "main" {
  name                = "${local.project_name}-${local.environment}-law"
  resource_group_name = data.azurerm_resource_group.main.name
}

module "network" {
  source = "../../modules/network"

  project_name        = local.project_name
  environment         = local.environment
  location            = local.location
  tags                = local.tags
  ingress_allowed_ips = local.ingress_allowed_ips
}

module "aks" {
  source = "../../modules/aks"

  project_name               = local.project_name
  environment                = local.environment
  location                   = local.location
  tags                       = local.tags
  aks_subnet_id              = module.network.aks_subnet_id
  app_gw_id                  = module.network.app_gw_id
  log_analytics_workspace_id = data.azurerm_log_analytics_workspace.main.id
  api_server_authorized_ips  = local.api_server_authorized_ips
  node_vm_size               = local.aks_node_vm_size
  node_min_count             = local.aks_node_min_count
  node_max_count             = local.aks_node_max_count
}

module "acr" {
  source = "../../modules/acr"

  project_name        = local.project_name
  environment         = local.environment
  location            = local.location
  resource_group_name = data.azurerm_resource_group.main.name
  name_suffix         = local.acr_name_suffix
  tags                = local.tags
}

resource "azurerm_role_assignment" "agic_appgw_contributor" {
  scope                = module.network.app_gw_id
  role_definition_name = "Contributor"
  principal_id         = module.aks.agic_identity_object_id
}

resource "azurerm_role_assignment" "agic_vnet_network_contributor" {
  scope                = module.network.vnet_id
  role_definition_name = "Network Contributor"
  principal_id         = module.aks.agic_identity_object_id
}

resource "azurerm_role_assignment" "agic_rg_reader" {
  scope                = data.azurerm_resource_group.main.id
  role_definition_name = "Reader"
  principal_id         = module.aks.agic_identity_object_id
}

resource "azurerm_role_assignment" "kubelet_acr_pull" {
  scope                = module.acr.acr_id
  role_definition_name = "AcrPull"
  principal_id         = module.aks.kubelet_identity_object_id
}

resource "azurerm_role_assignment" "aks_cluster_admin" {
  for_each = toset(local.aks_cluster_admin_object_ids)

  scope                = module.aks.cluster_id
  role_definition_name = "Azure Kubernetes Service RBAC Cluster Admin"
  principal_id         = each.value
}
