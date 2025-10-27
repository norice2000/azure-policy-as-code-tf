# Outputs for Complete Modular Policy as Code Configuration with Exemptions

# ==============================================================================
# POLICY DEFINITION OUTPUTS
# ==============================================================================

output "policy_definitions" {
  description = "Map of all created policy definitions"
  value = {
    functionapp_ip = {
      id           = module.policy_functionapp_ip.id
      name         = module.policy_functionapp_ip.name
      display_name = module.policy_functionapp_ip.display_name
    }
    tag_enforcement = var.enable_tag_policy ? {
      id           = module.policy_tag_enforcement[0].id
      name         = module.policy_tag_enforcement[0].name
      display_name = module.policy_tag_enforcement[0].display_name
    } : null
  }
}

# ==============================================================================
# POLICY ASSIGNMENT OUTPUTS
# ==============================================================================

output "policy_assignments" {
  description = "Map of all created policy assignments"
  value = {
    functionapp_ip = {
      id           = module.assignment_functionapp_ip.id
      name         = module.assignment_functionapp_ip.name
      principal_id = module.assignment_functionapp_ip.principal_id
      enforcement  = var.enable_enforcement ? "ENFORCE" : "AUDIT"
    }
    tag_enforcement = var.enable_tag_policy ? {
      id          = module.assignment_tag_enforcement[0].id
      name        = module.assignment_tag_enforcement[0].name
      enforcement = var.enable_enforcement ? "ENFORCE" : "AUDIT"
    } : null
  }
}

# ==============================================================================
# POLICY EXEMPTION OUTPUTS
# ==============================================================================

output "policy_exemptions" {
  description = "Map of all created policy exemptions"
  value = var.enable_exemptions ? {
    legacy_functionapp = {
      id                 = module.exemption_legacy_functionapp[0].id
      name               = module.exemption_legacy_functionapp[0].name
      exemption_category = module.exemption_legacy_functionapp[0].exemption_category
      expires_on         = module.exemption_legacy_functionapp[0].expires_on
    }
    dev_testing_functionapp = {
      id                 = module.exemption_dev_testing[0].id
      name               = module.exemption_dev_testing[0].name
      exemption_category = module.exemption_dev_testing[0].exemption_category
      expires_on         = module.exemption_dev_testing[0].expires_on
    }
    marketplace_tags = var.enable_tag_policy ? {
      id                 = module.exemption_marketplace_tags[0].id
      name               = module.exemption_marketplace_tags[0].name
      exemption_category = module.exemption_marketplace_tags[0].exemption_category
      expires_on         = "Permanent"
    } : null
  } : null
}

# ==============================================================================
# DEPLOYMENT STATUS
# ==============================================================================

output "deployment_status" {
  description = "Current deployment configuration status"
  value = {
    enforcement_mode = var.enable_enforcement ? "ENFORCE" : "AUDIT"
    exemptions_enabled = var.enable_exemptions
    tag_policy_enabled = var.enable_tag_policy
    resource_group = var.test_resource_group_name
    subscription_id = data.azurerm_subscription.current.subscription_id
  }
}

# ==============================================================================
# TESTING INFORMATION
# ==============================================================================

output "test_commands" {
  description = "Commands for testing policies and exemptions"
  value = <<-EOT
    
    ╔════════════════════════════════════════════════════════════════════════════╗
    ║                    POLICY TESTING COMMANDS                                 ║
    ╚════════════════════════════════════════════════════════════════════════════╝
    
    📊 Check compliance for all policies:
    ────────────────────────────────────────────────────────────────────────────
    az policy state list --resource-group ${var.test_resource_group_name} --output table
    
    📊 Check specific policy compliance:
    ────────────────────────────────────────────────────────────────────────────
    Function App IP: 
    az policy state list \
      --policy-assignment "${module.assignment_functionapp_ip.name}" \
      --resource-group ${var.test_resource_group_name} --output table
    
    🔄 Trigger compliance scan:
    ────────────────────────────────────────────────────────────────────────────
    az policy state trigger-scan --resource-group ${var.test_resource_group_name}
    
    🔧 Create remediation task:
    ────────────────────────────────────────────────────────────────────────────
    az policy remediation create \
      --name "remediate-$(date +%s)" \
      --policy-assignment "${module.assignment_functionapp_ip.id}" \
      --resource-group ${var.test_resource_group_name}
    
    ${var.enable_exemptions ? "🎯 List policy exemptions:\n────────────────────────────────────────────────────────────────────────────\naz policy exemption list --resource-group ${var.test_resource_group_name} --output table\n\n🔍 Check exemption details:\n────────────────────────────────────────────────────────────────────────────\naz policy exemption show \\\n  --name \"${module.exemption_legacy_functionapp[0].name}\" \\\n  --resource-group ${var.test_resource_group_name}\n" : ""}
    ✅ Enable enforcement (after testing):
    ────────────────────────────────────────────────────────────────────────────
    terraform apply -var="enable_enforcement=true"
    
    ${!var.enable_exemptions ? "🎯 Enable exemptions (when needed):\n────────────────────────────────────────────────────────────────────────────\nterraform apply -var=\"enable_exemptions=true\"\n" : ""}
    📖 View in Portal:
    ────────────────────────────────────────────────────────────────────────────
    Policies:    https://portal.azure.com/#blade/Microsoft_Azure_Policy/PolicyMenuBlade/Compliance
    Exemptions:  https://portal.azure.com/#blade/Microsoft_Azure_Policy/PolicyMenuBlade/Exemptions
    
  EOT
}

# ==============================================================================
# EXEMPTION MANAGEMENT GUIDE
# ==============================================================================

output "exemption_guide" {
  description = "Guide for managing policy exemptions"
  value = <<-EOT
    
    ╔════════════════════════════════════════════════════════════════════════════╗
    ║                    POLICY EXEMPTION MANAGEMENT                             ║
    ╚════════════════════════════════════════════════════════════════════════════╝
    
    📋 Exemption Categories:
    ────────────────────────────────────────────────────────────────────────────
    • Waiver:    Policy requirement doesn't apply to the resource
    • Mitigated: Alternative controls are in place
    
    📁 Current Exemptions (if enabled):
    ────────────────────────────────────────────────────────────────────────────
    ${var.enable_exemptions ? "✓ legacy-functionapp-exemption (Mitigated) - Expires: 2026-03-31\n    ✓ dev-testing-exemption (Waiver) - Expires: 2025-12-31\n    ${var.enable_tag_policy ? "✓ marketplace-resource-exemption (Waiver) - Permanent" : ""}" : "✗ Exemptions are currently disabled\n    Enable with: terraform apply -var=\"enable_exemptions=true\""}
    
    ➕ Add New Exemption:
    ────────────────────────────────────────────────────────────────────────────
    1. Create JSON file in: policies/<policy-name>/exemptions.<scope-name>/
    2. Use exemption template (see EXEMPTIONS.md)
    3. Add module reference in main-modular-complete.tf
    4. Run: terraform apply
    
    🔧 Use Exemption Generator:
    ────────────────────────────────────────────────────────────────────────────
    ./new-exemption.sh <policy-name> <exemption-name> <category>
    
    📖 Best Practices:
    ────────────────────────────────────────────────────────────────────────────
    • Always include detailed description and justification
    • Set expiration dates for temporary exemptions
    • Document compensating controls for mitigated exemptions
    • Include approval information in metadata
    • Review exemptions quarterly
    • Use ticket/reference numbers for tracking
    
  EOT
}

# ==============================================================================
# NEXT STEPS
# ==============================================================================

output "next_steps" {
  description = "Recommended next steps based on current configuration"
  value = <<-EOT
    
    ╔════════════════════════════════════════════════════════════════════════════╗
    ║                         NEXT STEPS                                         ║
    ╚════════════════════════════════════════════════════════════════════════════╝
    
    Current Status:
    • Enforcement: ${var.enable_enforcement ? "✓ ENABLED" : "⏸ AUDIT MODE"}
    • Exemptions: ${var.enable_exemptions ? "✓ ENABLED" : "⏸ DISABLED"}
    • Example Policy: ${var.enable_tag_policy ? "✓ ENABLED" : "⏸ DISABLED"}
    
    ${!var.enable_enforcement ? "1️⃣  Test in Audit Mode (Current):\n   • Wait 10-15 minutes for policy evaluation\n   • Run: make check-compliance\n   • Verify policies are working correctly\n   • Test remediation: make remediate\n\n" : ""}${!var.enable_enforcement ? "2️⃣  Enable Enforcement (After Testing):\n   terraform apply -var=\"enable_enforcement=true\"\n\n" : ""}${!var.enable_exemptions ? "3️⃣  Enable Exemptions (When Needed):\n   terraform apply -var=\"enable_exemptions=true\"\n\n" : ""}4️⃣  Add More Policies:
   • Use: ./new-policy.sh <policy-name>
   • Follow: POLICY_MANAGEMENT.md guide
   • Example policies available in /policies folder
    
    5️⃣  Review Exemptions:
   ${var.enable_exemptions ? "• Check expiration dates\n   • Validate compensating controls\n   • Update metadata as needed" : "• Enable exemptions first\n   • Review EXEMPTIONS.md guide\n   • Use ./new-exemption.sh to create"}
    
    📚 Documentation:
    • POLICY_MANAGEMENT.md - Complete policy management guide
    • EXEMPTIONS.md - Exemption management guide
    • README-MODULAR.md - Architecture overview
    
  EOT
}
