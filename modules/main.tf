# Reusable Policy Exemption Module
# modules/policy-exemption/main.tf

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

resource "azurerm_resource_policy_exemption" "this" {
  count = var.scope_type == "resource" ? 1 : 0

  name                            = var.name
  display_name                    = var.display_name
  description                     = var.description
  resource_id                     = var.scope_id
  policy_assignment_id            = var.policy_assignment_id
  exemption_category              = var.exemption_category
  expires_on                      = var.expires_on
  policy_definition_reference_ids = var.policy_definition_reference_ids
  metadata                        = var.metadata != null ? jsonencode(var.metadata) : null
}

resource "azurerm_resource_group_policy_exemption" "this" {
  count = var.scope_type == "resource_group" ? 1 : 0

  name                            = var.name
  display_name                    = var.display_name
  description                     = var.description
  resource_group_id               = var.scope_id
  policy_assignment_id            = var.policy_assignment_id
  exemption_category              = var.exemption_category
  expires_on                      = var.expires_on
  policy_definition_reference_ids = var.policy_definition_reference_ids
  metadata                        = var.metadata != null ? jsonencode(var.metadata) : null
}

resource "azurerm_subscription_policy_exemption" "this" {
  count = var.scope_type == "subscription" ? 1 : 0

  name                            = var.name
  display_name                    = var.display_name
  description                     = var.description
  subscription_id                 = var.scope_id
  policy_assignment_id            = var.policy_assignment_id
  exemption_category              = var.exemption_category
  expires_on                      = var.expires_on
  policy_definition_reference_ids = var.policy_definition_reference_ids
  metadata                        = var.metadata != null ? jsonencode(var.metadata) : null
}

resource "azurerm_management_group_policy_exemption" "this" {
  count = var.scope_type == "management_group" ? 1 : 0

  name                            = var.name
  display_name                    = var.display_name
  description                     = var.description
  management_group_id             = var.scope_id
  policy_assignment_id            = var.policy_assignment_id
  exemption_category              = var.exemption_category
  expires_on                      = var.expires_on
  policy_definition_reference_ids = var.policy_definition_reference_ids
  metadata                        = var.metadata != null ? jsonencode(var.metadata) : null
}

locals {
  exemption_id = (
    var.scope_type == "resource" ? try(azurerm_resource_policy_exemption.this[0].id, null) :
    var.scope_type == "resource_group" ? try(azurerm_resource_group_policy_exemption.this[0].id, null) :
    var.scope_type == "subscription" ? try(azurerm_subscription_policy_exemption.this[0].id, null) :
    var.scope_type == "management_group" ? try(azurerm_management_group_policy_exemption.this[0].id, null) :
    null
  )
}