

locals {
  # Map environment to realm, used for naming and tags.
  realm_by_env = {
    dev  = "shire"
    prod = "gondor"
  }
  

  realm = local.realm_by_env[var.environment]

  vnet_addresses_by_env = {
    dev  = "10.0.0.0/16"
    prod = "10.2.0.0/16" # Using 10.2/16 instead of 10.1/16 assuming that in the future there could be another intermediate environment "preproduction"
  }
  subnet_addresses_by_env = {
    dev  = "10.0.0.0/24"
    prod = "10.2.0.0/24"
  }

  common_tags = merge(
    var.tags,
    {
      environment = var.environment
      realm       = local.realm
    }
  )
}

# -----------------------------
# Resource Group
# -----------------------------

resource "azurerm_resource_group" "middleearth" {
  name     = "rg-${var.project_name}-${var.environment}"
  location = var.location

  tags = local.common_tags
}

# -----------------------------
# Networking (VNet + Subnet)
# -----------------------------

resource "azurerm_virtual_network" "middleearth" {
  name                = "vnet-${local.realm}-${var.environment}"
  resource_group_name = azurerm_resource_group.middleearth.name

  address_space = [
    local.vnet_addresses_by_env[var.environment]
  ]

  location = azurerm_resource_group.middleearth.location
  tags     = local.common_tags
}

resource "azurerm_subnet" "shire_app" {
  name                 = "snet-${local.realm}-app-${var.environment}"
  resource_group_name  = azurerm_resource_group.middleearth.name
  virtual_network_name = azurerm_virtual_network.middleearth.name

  address_prefixes = [
    local.subnet_addresses_by_env[var.environment]
  ]
}

# -----------------------------
# App Service Plan + App
# -----------------------------

resource "azurerm_app_service_plan" "shire_plan" {
  name                = "asp-${local.realm}-${var.environment}"
  resource_group_name = azurerm_resource_group.middleearth.name
  location            = azurerm_resource_group.middleearth.location

  kind = "Linux"
  reserved = true # Required for Linux kind
  sku {
    tier = "Basic"
    size = "B1"
  }

  tags = local.common_tags
}

resource "azurerm_app_service" "shire_api" {
  name                = "app-${local.realm}-api-${var.environment}"
  resource_group_name = azurerm_resource_group.middleearth.name
  location            = azurerm_resource_group.middleearth.location
  app_service_plan_id = azurerm_app_service_plan.shire_plan.id

  https_only = true

  site_config {
    linux_fx_version = "DOTNETCORE|8.0"
  }

  identity {
    type = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.shire_api.id]
  }
  
  key_vault_reference_identity_id = azurerm_user_assigned_identity.shire_api.id # Required if accessing secrets via KeyVault
  
  app_settings = {
    "WEBSITE_RUN_FROM_PACKAGE" = "1"
    "REALM"                    = local.realm
    "ENVIRONMENT"              = var.environment
    # TODO: In a real setup, secrets would come from Key Vault.
    # e.g. "ConnectionStrings__Database" retrieved via Key Vault reference.
    "ConnectionStrings__Database"                   = "@Microsoft.KeyVault(VaultName=${azurerm_key_vault.one_ring.name};SecretName=CSDatabase)" # Standard for accessing to KeyVault secrets from App Service. CSDatabase would be the name of the Secret ID stored in Keyvault. 
  }


  tags = local.common_tags
}

# -----------------------------
# Managed Identity (optional)
# -----------------------------

# NOTE:
# We include this as a placeholder for a user-assigned identity if you
# prefer that pattern. You can either:
#  - Complete and use this identity with App Service, OR
#  - Stick to the system-assigned identity on the App Service.
#
# In either case, make sure the Key Vault access policy is correct.

resource "azurerm_user_assigned_identity" "shire_api" {
  name                = "uai-${local.realm}-api-${var.environment}"
  resource_group_name = azurerm_resource_group.middleearth.name
  location            = azurerm_resource_group.middleearth.location

  tags = local.common_tags
}

# -----------------------------
# Key Vault (One Ring)
# -----------------------------

resource "azurerm_key_vault" "one_ring" {
  name                = "kv-${local.realm}-one-ring-${var.environment}"
  resource_group_name = azurerm_resource_group.middleearth.name
  location            = azurerm_resource_group.middleearth.location

  # FIXME: Choose an appropriate SKU for this scenario.
  sku_name = "standard" # Standard is valid for this use case. If BYOK or Cloud HSM was required, we would need to use "premium".

  tenant_id = var.tenant_id

  
  # FIXME: Restrict network access sensibly (no wide-open pattern).
  public_network_access_enabled = false # Disabling public network access forces us to use Private endpoints. I have not created the private endpoint along with the Private DNS zone as I believe it is outside of this exercise purpose, but it would be required to make it work properly. 
  
  # For this exercise, you may leave this as-is, but describe what you
  # would do in a real environment in QUESTIONS.md.

  purge_protection_enabled   = false
  soft_delete_retention_days = 7

  tags = local.common_tags
}

# TODO:
# Wire up an access policy so that the shire-api can read secrets using its
# managed identity (system- or user-assigned). You may choose one approach
# and implement it.

# Example (incomplete, for you to fix/finish):

resource "azurerm_key_vault_access_policy" "shire_api" {
  key_vault_id = azurerm_key_vault.one_ring.id

  tenant_id = azurerm_key_vault.one_ring.tenant_id
  object_id = azurerm_app_service.shire_api.identity[0].principal_id

  secret_permissions = [
    "Get" # I'd say only Get permission is required to read secrets from KeyVault, but maybe I am wrong. I'd test if it works this way and if not, I'd add the List permission as well. 
  ]
}

# -----------------------------
# Hints for dev/prod split
# -----------------------------
#
# - Currently, this configuration assumes a single environment via var.environment.
# - For this exercise, you can:
#   - Use different values of var.environment (dev/prod) with separate state files, OR
#   - Introduce a simple pattern using for_each or modules.
#
# - We are not prescribing one “correct” solution; we are interested in your reasoning.
#
# TODO:
#  - Extend this configuration so that a prod (Gondor) environment can be defined
#    alongside dev (Shire) with minimal duplication and sensible naming.
