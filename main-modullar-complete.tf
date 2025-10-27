# Main Terraform Configuration - Complete Azure Policy as Code with Exemptions
# This file demonstrates the full recommended structure from Azure Policy as Code

terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

# ==============================================================================
# DATA SOURCES
# ==============================================================================

# Get current subscription for dynamic scope IDs
data "azurerm_subscription" "current" {}

# Get test resource group
data "azurerm_resource_group" "test" {
  name = var.test_resource_group_name
}

# ==============================================================================
# LOCAL VARIABLES - Policy Definitions & Assignments
# ==============================================================================

locals {
  # Load policy definitions from JSON files
  functionapp_ip_policy = jsondecode(file("${path.module}/policies/functionapp-ip-restrictions/versions/policy-v1.json"))
  tag_policy            = jsondecode(file("${path.module}/policies/example-tag-enforcement/versions/policy-v1.json"))
  
  # Load assignment configurations
  functionapp_ip_assignment = jsondecode(file("${path.module}/policies/functionapp-ip-restrictions/assign.testresgroup01.json"))
  tag_assignment            = jsondecode(file("${path.module}/policies/example-tag-enforcement/assign.testresgroup01.json"))
  
  # Load exemptions for Function App IP policy
  functionapp_exemptions = var.enable_exemptions ? {
    legacy_app = jsondecode(file("${path.module}/policies/functionapp-ip-restrictions/exemptions.testresgroup01/legacy-functionapp-exemption.json"))
    dev_testing = jsondecode(file("${path.module}/policies/functionapp-ip-restrictions/exemptions.testresgroup01/dev-testing-exemption.json"))
  } : {}
  
  # Load exemptions for Tag policy (example)
  tag_exemptions = var.enable_exemptions && var.enable_tag_policy ? {
    marketplace = jsondecode(file("${path.module}/policies/example-tag-enforcement/exemptions.testresgroup01/marketplace-resource-exemption.json"))
  } : {}
}

# ==============================================================================
# POLICY DEFINITIONS
# ==============================================================================

# Policy 1: Function App IP Restrictions
module "policy_functionapp_ip" {
  source = "./modules/policy-definition"

  name         = local.functionapp_ip_policy.name
  display_name = local.functionapp_ip_policy.properties.displayName
  description  = local.functionapp_ip_policy.properties.description
  mode         = local.functionapp_ip_policy.properties.mode
  
  metadata    = local.functionapp_ip_policy.properties.metadata
  parameters  = local.functionapp_ip_policy.properties.parameters
  policy_rule = local.functionapp_ip_policy.properties.policyRule
}

# Policy 2: Tag Enforcement (Example - disabled by default)
module "policy_tag_enforcement" {
  count = var.enable_tag_policy ? 1 : 0
  
  source = "./modules/policy-definition"

  name         = local.tag_policy.name
  display_name = local.tag_policy.properties.displayName
  description  = local.tag_policy.properties.description
  mode         = local.tag_policy.properties.mode
  
  metadata    = local.tag_policy.properties.metadata
  parameters  = local.tag_policy.properties.parameters
  policy_rule = local.tag_policy.properties.policyRule
}

# ==============================================================================
# POLICY ASSIGNMENTS
# ==============================================================================

# Assignment 1: Function App IP Restrictions to Test RG
module "assignment_functionapp_ip" {
  source = "./modules/policy-assignment"

  name                 = local.functionapp_ip_assignment.name
  display_name         = local.functionapp_ip_assignment.properties.displayName
  description          = local.functionapp_ip_assignment.properties.description
  scope_type           = local.functionapp_ip_assignment.properties.scopeType
  scope_id             = data.azurerm_resource_group.test.id
  policy_definition_id = module.policy_functionapp_ip.id
  enforce              = var.enable_enforcement
  
  parameters = local.functionapp_ip_assignment.properties.parameters
  
  # For deployIfNotExists policies, we need managed identity
  location             = data.azurerm_resource_group.test.location
  identity_type        = "SystemAssigned"
  role_definition_ids  = local.functionapp_ip_assignment.properties.roleDefinitionIds

  non_compliance_messages = [
    {
      content = "Function Apps must have IP restrictions configured to allow only corporate network access. Please configure IP restrictions or request an exemption."
    }
  ]
}

# Assignment 2: Tag Enforcement to Test RG (Example - disabled by default)
module "assignment_tag_enforcement" {
  count = var.enable_tag_policy ? 1 : 0
  
  source = "./modules/policy-assignment"

  name                 = local.tag_assignment.name
  display_name         = local.tag_assignment.properties.displayName
  description          = local.tag_assignment.properties.description
  scope_type           = local.tag_assignment.properties.scopeType
  scope_id             = data.azurerm_resource_group.test.id
  policy_definition_id = module.policy_tag_enforcement[0].id
  enforce              = var.enable_enforcement
  
  parameters = local.tag_assignment.properties.parameters
  
  # This is a deny policy, so no managed identity needed
  location = null

  non_compliance_messages = [
    {
      content = "All resources must have the required tags. Please add the Environment tag with the value 'Test'."
    }
  ]
}

# ==============================================================================
# POLICY EXEMPTIONS
# ==============================================================================

# Exemption 1: Legacy Function App (Mitigated)
module "exemption_legacy_functionapp" {
  count = var.enable_exemptions ? 1 : 0
  
  source = "./modules/policy-exemption"

  name                 = local.functionapp_exemptions["legacy_app"].name
  display_name         = local.functionapp_exemptions["legacy_app"].properties.displayName
  description          = local.functionapp_exemptions["legacy_app"].properties.description
  scope_type           = local.functionapp_exemptions["legacy_app"].properties.scopeType
  scope_id             = replace(
    local.functionapp_exemptions["legacy_app"].properties.scopeId,
    "{subscription-id}",
    data.azurerm_subscription.current.subscription_id
  )
  policy_assignment_id = module.assignment_functionapp_ip.id
  exemption_category   = local.functionapp_exemptions["legacy_app"].properties.exemptionCategory
  expires_on           = local.functionapp_exemptions["legacy_app"].properties.expiresOn
  
  metadata = local.functionapp_exemptions["legacy_app"].properties.metadata
}

# Exemption 2: Dev Testing Function App (Waiver)
module "exemption_dev_testing" {
  count = var.enable_exemptions ? 1 : 0
  
  source = "./modules/policy-exemption"

  name                 = local.functionapp_exemptions["dev_testing"].name
  display_name         = local.functionapp_exemptions["dev_testing"].properties.displayName
  description          = local.functionapp_exemptions["dev_testing"].properties.description
  scope_type           = local.functionapp_exemptions["dev_testing"].properties.scopeType
  scope_id             = replace(
    local.functionapp_exemptions["dev_testing"].properties.scopeId,
    "{subscription-id}",
    data.azurerm_subscription.current.subscription_id
  )
  policy_assignment_id = module.assignment_functionapp_ip.id
  exemption_category   = local.functionapp_exemptions["dev_testing"].properties.exemptionCategory
  expires_on           = local.functionapp_exemptions["dev_testing"].properties.expiresOn
  
  metadata = local.functionapp_exemptions["dev_testing"].properties.metadata
}

# Exemption 3: Marketplace Resources (Waiver) - only if tag policy is enabled
module "exemption_marketplace_tags" {
  count = var.enable_exemptions && var.enable_tag_policy ? 1 : 0
  
  source = "./modules/policy-exemption"

  name                 = local.tag_exemptions["marketplace"].name
  display_name         = local.tag_exemptions["marketplace"].properties.displayName
  description          = local.tag_exemptions["marketplace"].properties.description
  scope_type           = local.tag_exemptions["marketplace"].properties.scopeType
  scope_id             = replace(
    local.tag_exemptions["marketplace"].properties.scopeId,
    "{subscription-id}",
    data.azurerm_subscription.current.subscription_id
  )
  policy_assignment_id = module.assignment_tag_enforcement[0].id
  exemption_category   = local.tag_exemptions["marketplace"].properties.exemptionCategory
  expires_on           = null # Permanent exemption
  
  metadata = local.tag_exemptions["marketplace"].properties.metadata
}