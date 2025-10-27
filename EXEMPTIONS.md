# Azure Policy Exemptions - Complete Guide

This guide covers how to manage policy exemptions following Azure Policy as Code best practices.

## 📚 Table of Contents

- [Understanding Exemptions](#understanding-exemptions)
- [Exemption Categories](#exemption-categories)
- [When to Use Exemptions](#when-to-use-exemptions)
- [Exemption Structure](#exemption-structure)
- [Adding New Exemptions](#adding-new-exemptions)
- [Best Practices](#best-practices)
- [Examples](#examples)
- [Lifecycle Management](#lifecycle-management)

## 🎯 Understanding Exemptions

Policy exemptions allow you to exclude specific resources from policy requirements when:
- The policy requirement doesn't apply to the resource
- Alternative compensating controls are in place
- Temporary exception is needed during transition

**Important:** Exemptions should be the exception, not the rule. Every exemption should be:
- Well documented
- Regularly reviewed
- Have an expiration date (when appropriate)
- Include justification and approval

## 📋 Exemption Categories

Azure supports two exemption categories:

### 1. Waiver
**Use when:** The policy requirement fundamentally doesn't apply to the resource.

**Examples:**
- Legacy system being decommissioned
- Test/development resource with different requirements
- Third-party managed resources (Marketplace)
- Resources with technical limitations

```json
{
  "exemptionCategory": "Waiver",
  "expiresOn": "2025-12-31T23:59:59Z"
}
```

### 2. Mitigated
**Use when:** Alternative compensating controls are in place that achieve the same security/compliance objective.

**Examples:**
- Using Azure Front Door instead of IP restrictions
- VNet integration instead of public IP restrictions
- Alternative encryption method
- Different but equivalent security control

**Required:** Document the compensating controls in the description and metadata.

```json
{
  "exemptionCategory": "Mitigated",
  "description": "Compensating controls: VNet integration enabled, NSG rules configured, Azure Firewall in place",
  "metadata": {
    "compensatingControls": [
      "VNet Integration",
      "Network Security Group",
      "Azure Firewall"
    ]
  }
}
```

## ⚖️ When to Use Exemptions

### ✅ Valid Use Cases

1. **Technical Limitations**
   - Resource doesn't support the required configuration
   - Third-party managed resources
   - Platform limitations

2. **Transition Periods**
   - During migration to compliant configuration
   - Waiting for feature availability
   - Planned remediation with timeline

3. **Compensating Controls**
   - Alternative security measures in place
   - Different but equivalent approach
   - Business-specific requirements

4. **Testing & Development**
   - Temporary exemption for testing
   - POC environments
   - Integration testing scenarios

### ❌ Invalid Use Cases

1. **Convenience** - "It's easier to exempt than fix"
2. **Lack of Understanding** - "Not sure how to comply"
3. **Budget Constraints** - "Too expensive to fix"
4. **Time Pressure** - "Need to deploy quickly"
5. **Permanent Workarounds** - Unless truly justified

## 📁 Exemption Structure

Following Azure Policy as Code recommendations:

```
policies/
  my-policy/
    versions/
      policy-v1.json
    assign.testresgroup01.json
    assign.production.json
    exemptions.testresgroup01/        # Exemptions for testresgroup01 assignment
      exemption-name.json
      another-exemption.json
    exemptions.production/            # Exemptions for production assignment
      prod-exemption.json
```

### Exemption JSON Format

```json
{
  "name": "unique-exemption-name",
  "properties": {
    "displayName": "Human Readable Exemption Name",
    "description": "Detailed description explaining why this exemption is needed, what compensating controls are in place, and any planned remediation.",
    "policyAssignmentId": "/subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Authorization/policyAssignments/{assignment-name}",
    "exemptionCategory": "Waiver",
    "expiresOn": "2025-12-31T23:59:59Z",
    "scopeType": "resource",
    "scopeId": "/subscriptions/{sub-id}/resourceGroups/{rg}/providers/{provider}/{resource-type}/{resource-name}",
    "policyDefinitionReferenceIds": [],
    "metadata": {
      "requestedBy": "Team/Person Name",
      "approvedBy": "Approver Name",
      "ticketNumber": "TICKET-12345",
      "reviewDate": "2025-06-30",
      "compensatingControls": ["Control 1", "Control 2"],
      "reason": "Detailed reason",
      "notes": "Additional context"
    }
  }
}
```

### Field Descriptions

| Field | Required | Description |
|-------|----------|-------------|
| `name` | Yes | Unique identifier (lowercase, hyphens) |
| `displayName` | Yes | Human-readable name |
| `description` | Yes | Detailed justification |
| `policyAssignmentId` | Yes | Policy assignment to exempt from |
| `exemptionCategory` | Yes | "Waiver" or "Mitigated" |
| `expiresOn` | No | RFC3339 timestamp or null for permanent |
| `scopeType` | Yes | "resource", "resource_group", "subscription", or "management_group" |
| `scopeId` | Yes | Full resource ID of the scope |
| `policyDefinitionReferenceIds` | No | For initiative assignments only |
| `metadata` | No | Additional tracking information |

## ➕ Adding New Exemptions

### Method 1: Using the Generator Script (Recommended)

```bash
./new-exemption.sh <policy-name> <exemption-name> <category>

# Example
./new-exemption.sh functionapp-ip-restrictions legacy-system Mitigated
```

This creates:
1. Exemption JSON file in correct location
2. Terraform module code snippet
3. Documentation template

### Method 2: Manual Creation

#### Step 1: Create Exemption JSON

Create file: `policies/<policy-name>/exemptions.<scope-name>/<exemption-name>.json`

```json
{
  "name": "my-exemption",
  "properties": {
    "displayName": "My Exemption",
    "description": "Detailed description...",
    "policyAssignmentId": "/subscriptions/{sub}/resourceGroups/testresgroup01/providers/Microsoft.Authorization/policyAssignments/my-assignment",
    "exemptionCategory": "Waiver",
    "expiresOn": "2025-12-31T23:59:59Z",
    "scopeType": "resource",
    "scopeId": "/subscriptions/{sub}/resourceGroups/testresgroup01/providers/Microsoft.Compute/virtualMachines/my-vm",
    "metadata": {
      "requestedBy": "Platform Team",
      "approvedBy": "Security Lead",
      "ticketNumber": "SEC-789"
    }
  }
}
```

#### Step 2: Add to Terraform Configuration

In `main-modular-complete.tf`, add to locals:

```hcl
locals {
  my_policy_exemptions = var.enable_exemptions ? {
    my_exemption = jsondecode(file("${path.module}/policies/my-policy/exemptions.testresgroup01/my-exemption.json"))
  } : {}
}
```

Add exemption module:

```hcl
module "exemption_my_exemption" {
  count = var.enable_exemptions ? 1 : 0
  
  source = "./modules/policy-exemption"

  name                 = local.my_policy_exemptions["my_exemption"].name
  display_name         = local.my_policy_exemptions["my_exemption"].properties.displayName
  description          = local.my_policy_exemptions["my_exemption"].properties.description
  scope_type           = local.my_policy_exemptions["my_exemption"].properties.scopeType
  scope_id             = replace(
    local.my_policy_exemptions["my_exemption"].properties.scopeId,
    "{subscription-id}",
    data.azurerm_subscription.current.subscription_id
  )
  policy_assignment_id = module.assignment_my_policy.id
  exemption_category   = local.my_policy_exemptions["my_exemption"].properties.exemptionCategory
  expires_on           = local.my_policy_exemptions["my_exemption"].properties.expiresOn
  
  metadata = local.my_policy_exemptions["my_exemption"].properties.metadata
}
```

#### Step 3: Deploy

```bash
terraform apply -var="enable_exemptions=true"
```

## 📖 Best Practices

### 1. Documentation Requirements

**Minimum Required Documentation:**
- Clear description of why exemption is needed
- Who requested and approved the exemption
- Reference/ticket number for tracking
- For Mitigated: List of compensating controls
- For temporary: Planned remediation date

**Example:**
```json
{
  "description": "Legacy function app cannot support IP restrictions due to third-party webhook integrations from unknown IPs. Compensating controls: 1) Azure WAF enabled with custom rules, 2) Application-level authentication, 3) DDoS protection enabled, 4) Security monitoring alerts configured. Planned migration to VNet integration by Q2 2026.",
  "metadata": {
    "requestedBy": "Platform Team Lead - John Smith",
    "approvedBy": "Security Architect - Jane Doe",
    "ticketNumber": "SEC-12345",
    "approvalDate": "2025-10-15",
    "reviewDate": "2025-12-31",
    "compensatingControls": [
      "Azure WAF with custom rules",
      "Application-level authentication",
      "DDoS protection enabled",
      "24/7 security monitoring"
    ],
    "remediationPlan": "Migrate to VNet integration in Q2 2026"
  }
}
```

### 2. Expiration Dates

**Use expiration dates for:**
- Temporary exemptions during transition
- Testing/development exemptions
- Time-bound technical limitations

**Don't set expiration for:**
- Permanent technical limitations
- Third-party managed resources
- When timeline is truly unknown

**Set realistic dates:**
- 3-6 months for transition periods
- 1 year maximum for "temporary" exemptions
- Review quarterly even if no expiration

```json
{
  "expiresOn": "2026-03-31T23:59:59Z",  // End of Q1 2026
  "metadata": {
    "reviewDate": "2025-12-31"  // Review before expiration
  }
}
```

### 3. Scope Granularity

**Most specific scope possible:**
- ✅ Single resource (preferred when possible)
- ⚠️ Resource group (when multiple resources affected)
- ⚠️ Subscription (rare, requires strong justification)
- ❌ Management group (avoid except for platform-level)

```json
// Good - specific resource
{
  "scopeType": "resource",
  "scopeId": "/subscriptions/{sub}/resourceGroups/rg/providers/Microsoft.Web/sites/my-app"
}

// Acceptable - multiple resources in RG affected
{
  "scopeType": "resource_group",
  "scopeId": "/subscriptions/{sub}/resourceGroups/legacy-apps"
}

// Requires strong justification
{
  "scopeType": "subscription",
  "scopeId": "/subscriptions/{sub}"
}
```

### 4. Review Process

**Quarterly Review:**
1. List all active exemptions
2. Check if exemptions are still needed
3. Verify compensating controls are in place
4. Update or remove outdated exemptions
5. Check for approaching expiration dates

**Commands:**
```bash
# List all exemptions
az policy exemption list --resource-group testresgroup01 --output table

# Check exemptions expiring soon
az policy exemption list --query "[?properties.expiresOn<'2025-12-31']" --output table

# Review exemption details
az policy exemption show --name my-exemption --resource-group testresgroup01
```

### 5. Metadata Standards

**Required metadata fields:**
```json
{
  "metadata": {
    "requestedBy": "Team or person name",
    "approvedBy": "Approver name and role",
    "ticketNumber": "Tracking reference",
    "createdDate": "2025-10-27",
    "reviewDate": "2025-12-31"
  }
}
```

**Additional recommended fields:**
```json
{
  "metadata": {
    "businessJustification": "Why business needs this",
    "technicalJustification": "Technical reasons",
    "compensatingControls": ["Control 1", "Control 2"],
    "remediationPlan": "How and when to fix",
    "riskAcceptance": "Risk acknowledged by X",
    "relatedDocuments": ["Link to design doc", "Link to approval"]
  }
}
```

## 💡 Examples

### Example 1: Legacy Application (Mitigated)

```json
{
  "name": "legacy-app-ip-restriction-exemption",
  "properties": {
    "displayName": "Legacy Application - IP Restriction Exemption",
    "description": "Legacy application requires access from dynamic IP addresses for webhook callbacks from payment provider. Cannot implement IP restrictions without breaking functionality. Compensating controls: TLS 1.3 enforced, API key authentication, rate limiting, WAF with OWASP rules, 24/7 monitoring.",
    "policyAssignmentId": "/subscriptions/xxx/resourceGroups/production/providers/Microsoft.Authorization/policyAssignments/enforce-ip-restrictions",
    "exemptionCategory": "Mitigated",
    "expiresOn": "2026-06-30T23:59:59Z",
    "scopeType": "resource",
    "scopeId": "/subscriptions/xxx/resourceGroups/production/providers/Microsoft.Web/sites/legacy-payment-app",
    "metadata": {
      "requestedBy": "Application Team - Mike Johnson",
      "approvedBy": "Security Team - Sarah Williams",
      "ticketNumber": "SEC-5678",
      "approvalDate": "2025-10-20",
      "reviewDate": "2026-03-31",
      "compensatingControls": [
        "TLS 1.3 enforced",
        "API key authentication required",
        "Rate limiting: 100 req/min",
        "Azure WAF with OWASP Top 10 rules",
        "Azure DDoS Protection Standard",
        "24/7 SOC monitoring with alerts"
      ],
      "remediationPlan": "Migrate to VNet integration by Q2 2026 when payment provider supports static IPs",
      "riskAssessment": "Medium risk - accepted by CISO",
      "businessJustification": "Critical payment processing application generating $2M monthly revenue"
    }
  }
}
```

### Example 2: Development/Testing (Waiver)

```json
{
  "name": "dev-integration-testing",
  "properties": {
    "displayName": "Development - Integration Testing Environment",
    "description": "Development environment used for integration testing with external partners. Requires open network access during testing phase. This is a non-production environment with no real data.",
    "policyAssignmentId": "/subscriptions/xxx/resourceGroups/development/providers/Microsoft.Authorization/policyAssignments/enforce-network-rules",
    "exemptionCategory": "Waiver",
    "expiresOn": "2025-12-31T23:59:59Z",
    "scopeType": "resource_group",
    "scopeId": "/subscriptions/xxx/resourceGroups/dev-integration-test",
    "metadata": {
      "requestedBy": "Development Team Lead - Alex Chen",
      "approvedBy": "Engineering Manager - Pat Smith",
      "ticketNumber": "DEV-2345",
      "approvalDate": "2025-10-15",
      "reviewDate": "2025-11-30",
      "environment": "Development/Test",
      "dataClassification": "No sensitive data",
      "reason": "Temporary testing with multiple external partners with dynamic IPs",
      "remediationPlan": "Will be removed after testing phase completes in December 2025"
    }
  }
}
```

### Example 3: Third-Party Managed (Waiver - Permanent)

```json
{
  "name": "marketplace-databricks-exemption",
  "properties": {
    "displayName": "Azure Databricks - Marketplace Managed Service",
    "description": "Azure Databricks workspace managed by Microsoft through Azure Marketplace. Resource configuration is managed by Microsoft and cannot be modified to comply with custom tagging policies. This is a platform limitation of Marketplace managed services.",
    "policyAssignmentId": "/subscriptions/xxx/resourceGroups/analytics/providers/Microsoft.Authorization/policyAssignments/require-cost-center-tag",
    "exemptionCategory": "Waiver",
    "expiresOn": null,
    "scopeType": "resource",
    "scopeId": "/subscriptions/xxx/resourceGroups/analytics/providers/Microsoft.Databricks/workspaces/analytics-workspace",
    "metadata": {
      "requestedBy": "Data Platform Team",
      "approvedBy": "Cloud Architect",
      "ticketNumber": "PLAT-789",
      "approvalDate": "2025-10-01",
      "permanent": true,
      "reason": "Marketplace managed service - Microsoft controls resource tags",
      "platformLimitation": "Azure Databricks Marketplace offering",
      "alternativeTracking": "Cost tracked via separate cost center allocation rule"
    }
  }
}
```

### Example 4: Specific Resource Type Exemption

```json
{
  "name": "aks-system-nodepool-exemption",
  "properties": {
    "displayName": "AKS System Node Pool - Tag Exemption",
    "description": "AKS system node pools are automatically created and managed by Azure. These resources cannot have custom tags applied through policy as they are managed by the AKS control plane.",
    "policyAssignmentId": "/subscriptions/xxx/resourceGroups/kubernetes/providers/Microsoft.Authorization/policyAssignments/require-tags",
    "exemptionCategory": "Waiver",
    "expiresOn": null,
    "scopeType": "resource",
    "scopeId": "/subscriptions/xxx/resourceGroups/kubernetes/providers/Microsoft.ContainerService/managedClusters/prod-aks/agentPools/systempool",
    "metadata": {
      "requestedBy": "Platform Engineering",
      "approvedBy": "Principal Cloud Architect",
      "ticketNumber": "PLAT-456",
      "permanent": true,
      "reason": "AKS-managed system resources",
      "resourceType": "AKS System Node Pool",
      "alternativeCompliance": "Parent AKS cluster has required tags"
    }
  }
}
```

## 🔄 Lifecycle Management

### Phase 1: Request
1. Document business/technical justification
2. Identify compensating controls (if mitigated)
3. Determine appropriate scope
4. Set expiration date (if temporary)
5. Get approval from appropriate stakeholder

### Phase 2: Implementation
1. Create exemption JSON file
2. Add to Terraform configuration
3. Submit for review (PR in git)
4. Deploy via CI/CD or `terraform apply`

### Phase 3: Active Monitoring
1. Include in quarterly security reviews
2. Monitor for changes in circumstances
3. Validate compensating controls remain effective
4. Check for alternative solutions

### Phase 4: Renewal or Removal
1. **Before Expiration:**
   - Review if still needed
   - Update justification and dates
   - Re-approve if extending

2. **When No Longer Needed:**
   - Remove from Terraform config
   - Deploy to delete exemption
   - Document in git commit

3. **When Remediated:**
   - Implement proper compliance
   - Remove exemption
   - Document successful remediation

## 📊 Exemption Dashboard

### View All Exemptions

```bash
# List all exemptions in resource group
az policy exemption list \
  --resource-group testresgroup01 \
  --output table

# List exemptions with expiration dates
az policy exemption list \
  --query "[].{Name:name, Expires:properties.expiresOn, Category:properties.exemptionCategory}" \
  --output table

# Find exemptions expiring within 90 days
END_DATE=$(date -u -d "+90 days" +"%Y-%m-%dT%H:%M:%SZ")
az policy exemption list \
  --query "[?properties.expiresOn<'$END_DATE']" \
  --output table
```

### Check Exemption Details

```bash
# Show exemption details
az policy exemption show \
  --name my-exemption \
  --resource-group testresgroup01

# Export exemption for review
az policy exemption show \
  --name my-exemption \
  --resource-group testresgroup01 \
  --output json > exemption-review.json
```

## 🚨 Warning Signs

**Red flags that indicate exemption misuse:**

❌ Too many exemptions (>20% of resources)  
❌ Vague descriptions ("doesn't work", "legacy")  
❌ No expiration dates on temporary exemptions  
❌ No compensating controls for mitigated exemptions  
❌ Subscription-level exemptions without strong justification  
❌ Same exemption renewed multiple times  
❌ No approval information  
❌ Exemptions older than 2 years  

## ✅ Health Check

**Healthy exemption management:**

✓ <5% of resources have exemptions  
✓ All exemptions have detailed descriptions  
✓ Temporary exemptions have expiration dates  
✓ Mitigated exemptions list compensating controls  
✓ Regular quarterly reviews  
✓ Clear approval trail  
✓ Most specific scope used  
✓ Active lifecycle management  

## 📞 Support

### Creating Exemptions
- Use `./new-exemption.sh` script
- Follow examples in this guide
- Review JSON files in `/policies/*/exemptions.*/`

### Managing Exemptions
- Quarterly review process
- Update expiration dates as needed
- Remove when no longer required

### Questions
- Check Azure Policy documentation
- Review exemption examples
- Consult security/compliance team

---

**Remember:** Exemptions should be the exception, not the rule. Every exemption represents a gap in compliance that should be justified, documented, and regularly reviewed.