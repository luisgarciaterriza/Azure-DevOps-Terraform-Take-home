terraform {
  required_version = ">= 1.3.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
  }
}

provider "azurerm" {
  features {}

  # NOTE:
  # We intentionally do NOT set subscription details here, as you are not
  # expected to run `terraform apply` for this exercise.
  #
  # In a real setup you might set:
  # - subscription_id
  # - tenant_id
  # - client_id / client_secret (or use managed identities)
}
