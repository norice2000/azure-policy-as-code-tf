#!/bin/bash

# Helper Script to Create New Policy Exemption
# Usage: ./new-exemption.sh <policy-name> <exemption-name> <category> [scope-name]

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}"
echo "╔════════════════════════════════════════════════════════════════════════════╗"
echo "║                    Policy Exemption Generator                              ║"
echo "║                    Azure Policy as Code                                    ║"
echo "╚════════════════════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Check arguments
if [ $# -lt 3 ]; then
    echo "Usage: $0 <policy-name> <exemption-name> <category> [scope-name]"
    echo ""
    echo "Arguments:"
    echo "  policy-name      - Name of the policy (e.g., functionapp-ip-restrictions)"
    echo "  exemption-name   - Name for this exemption (e.g., legacy-app)"
    echo "  category         - Waiver or Mitigated"
    echo "  scope-name       - Optional scope name (default: testresgroup01)"
    echo ""
    echo "Examples:"
    echo "  $0 functionapp-ip-restrictions legacy-app Mitigated"
    echo "  $0 require-tags dev-testing Waiver testresgroup01"
    echo ""
    exit 1
fi

POLICY_NAME=$1
EXEMPTION_NAME=$2
CATEGORY=$3
SCOPE_NAME=${4:-testresgroup01}

# Validate category
if [[ "$CATEGORY" != "Waiver" ]] && [[ "$CATEGORY" != "Mitigated" ]]; then
    echo -e "${RED}❌ Category must be either 'Waiver' or 'Mitigated'${NC}"
    exit 1
fi

# Check if policy directory exists
POLICY_DIR="policies/${POLICY_NAME}"
if [ ! -d "$POLICY_DIR" ]; then
    echo -e "${RED}❌ Policy directory not found: $POLICY_DIR${NC}"
    echo "Available policies:"
    ls -1 policies/ 2>/dev/null || echo "  No policies found"
    exit 1
fi

# Create exemptions directory if it doesn't exist
EXEMPTION_DIR="${POLICY_DIR}/exemptions.${SCOPE_NAME}"
mkdir -p "$EXEMPTION_DIR"

EXEMPTION_FILE="${EXEMPTION_DIR}/${EXEMPTION_NAME}-exemption.json"

# Check if exemption already exists
if [ -f "$EXEMPTION_FILE" ]; then
    echo -e "${YELLOW}⚠ Exemption file already exists: $EXEMPTION_FILE${NC}"
    read -p "Do you want to overwrite? (y/n): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Cancelled."
        exit 0
    fi
fi

# Prompt for exemption details
echo ""
echo "Please provide the following information:"
echo ""
read -p "Display Name (e.g., 'Exemption for Legacy Application'): " DISPLAY_NAME
read -p "Scope Type (resource/resource_group/subscription): " SCOPE_TYPE
read -p "Resource Name (or leave empty for resource_group/subscription scope): " RESOURCE_NAME

echo ""
echo "Description (explain why this exemption is needed):"
echo "(Press Ctrl+D when done, or Enter twice for default)"
DESCRIPTION=$(cat)
if [ -z "$DESCRIPTION" ]; then
    if [ "$CATEGORY" == "Mitigated" ]; then
        DESCRIPTION="This resource requires an exemption due to [reason]. Compensating controls are in place including: [list controls]."
    else
        DESCRIPTION="This resource requires an exemption due to [reason]. The policy requirement does not apply because [explanation]."
    fi
fi

echo ""
read -p "Requested By (name/team): " REQUESTED_BY
read -p "Approved By (name/title): " APPROVED_BY
read -p "Ticket/Reference Number: " TICKET_NUMBER

echo ""
echo "Expiration date (YYYY-MM-DD) or 'never' for permanent:"
read -p "Expiration: " EXPIRATION_INPUT

if [ "$EXPIRATION_INPUT" == "never" ] || [ -z "$EXPIRATION_INPUT" ]; then
    EXPIRATION="null"
else
    # Validate date format
    if date -d "$EXPIRATION_INPUT" >/dev/null 2>&1; then
        EXPIRATION="\"${EXPIRATION_INPUT}T23:59:59Z\""
    else
        echo -e "${YELLOW}⚠ Invalid date format. Using default: 1 year from now${NC}"
        EXPIRATION="\"$(date -u -d "+1 year" +"%Y-%m-%dT23:59:59Z")\""
    fi
fi

# Build scope ID based on scope type
if [ "$SCOPE_TYPE" == "resource" ]; then
    if [ -z "$RESOURCE_NAME" ]; then
        echo -e "${RED}❌ Resource name is required for resource-level exemption${NC}"
        exit 1
    fi
    read -p "Resource Provider (e.g., Microsoft.Web): " RESOURCE_PROVIDER
    read -p "Resource Type (e.g., sites): " RESOURCE_TYPE
    SCOPE_ID="/subscriptions/{subscription-id}/resourceGroups/${SCOPE_NAME}/providers/${RESOURCE_PROVIDER}/${RESOURCE_TYPE}/${RESOURCE_NAME}"
elif [ "$SCOPE_TYPE" == "resource_group" ]; then
    SCOPE_ID="/subscriptions/{subscription-id}/resourceGroups/${SCOPE_NAME}"
elif [ "$SCOPE_TYPE" == "subscription" ]; then
    SCOPE_ID="/subscriptions/{subscription-id}"
else
    echo -e "${RED}❌ Invalid scope type. Must be: resource, resource_group, or subscription${NC}"
    exit 1
fi

# Build metadata based on category
if [ "$CATEGORY" == "Mitigated" ]; then
    echo ""
    echo "List compensating controls (comma-separated):"
    read -p "Controls: " CONTROLS
    IFS=',' read -ra CONTROL_ARRAY <<< "$CONTROLS"
    CONTROL_JSON="["
    for i in "${!CONTROL_ARRAY[@]}"; do
        CONTROL=$(echo "${CONTROL_ARRAY[$i]}" | xargs) # trim whitespace
        CONTROL_JSON+="\"$CONTROL\""
        if [ $i -lt $((${#CONTROL_ARRAY[@]}-1)) ]; then
            CONTROL_JSON+=","
        fi
    done
    CONTROL_JSON+="]"
    
    METADATA_EXTRA=",
    \"compensatingControls\": $CONTROL_JSON"
else
    METADATA_EXTRA=""
fi

# Create exemption JSON
echo -e "${GREEN}✓ Creating exemption JSON...${NC}"
cat > "$EXEMPTION_FILE" << EOF
{
  "name": "${EXEMPTION_NAME}-exemption",
  "properties": {
    "displayName": "${DISPLAY_NAME}",
    "description": "${DESCRIPTION}",
    "policyAssignmentId": "/subscriptions/{subscription-id}/resourceGroups/${SCOPE_NAME}/providers/Microsoft.Authorization/policyAssignments/ASSIGNMENT-NAME",
    "exemptionCategory": "${CATEGORY}",
    "expiresOn": ${EXPIRATION},
    "scopeType": "${SCOPE_TYPE}",
    "scopeId": "${SCOPE_ID}",
    "policyDefinitionReferenceIds": [],
    "metadata": {
      "requestedBy": "${REQUESTED_BY}",
      "approvedBy": "${APPROVED_BY}",
      "ticketNumber": "${TICKET_NUMBER}",
      "createdDate": "$(date -u +"%Y-%m-%d")",
      "reviewDate": "$(date -u -d "+3 months" +"%Y-%m-%d")"${METADATA_EXTRA}
    }
  }
}
EOF

# Generate Terraform code snippet
echo -e "${GREEN}✓ Generating Terraform code snippet...${NC}"
TERRAFORM_FILE="${EXEMPTION_DIR}/${EXEMPTION_NAME}-terraform-snippet.tf"

# Convert policy name to valid terraform identifier
POLICY_TF_NAME=$(echo "$POLICY_NAME" | tr '-' '_')
EXEMPTION_TF_NAME=$(echo "$EXEMPTION_NAME" | tr '-' '_')

cat > "$TERRAFORM_FILE" << EOF
# Add this to your main-modular-complete.tf file

# In locals block, add to ${POLICY_TF_NAME}_exemptions:
locals {
  ${POLICY_TF_NAME}_exemptions = var.enable_exemptions ? {
    # ... existing exemptions ...
    ${EXEMPTION_TF_NAME} = jsondecode(file("\${path.module}/policies/${POLICY_NAME}/exemptions.${SCOPE_NAME}/${EXEMPTION_NAME}-exemption.json"))
  } : {}
}

# Add exemption module:
module "exemption_${POLICY_TF_NAME}_${EXEMPTION_TF_NAME}" {
  count = var.enable_exemptions ? 1 : 0
  
  source = "./modules/policy-exemption"

  name                 = local.${POLICY_TF_NAME}_exemptions["${EXEMPTION_TF_NAME}"].name
  display_name         = local.${POLICY_TF_NAME}_exemptions["${EXEMPTION_TF_NAME}"].properties.displayName
  description          = local.${POLICY_TF_NAME}_exemptions["${EXEMPTION_TF_NAME}"].properties.description
  scope_type           = local.${POLICY_TF_NAME}_exemptions["${EXEMPTION_TF_NAME}"].properties.scopeType
  scope_id             = replace(
    local.${POLICY_TF_NAME}_exemptions["${EXEMPTION_TF_NAME}"].properties.scopeId,
    "{subscription-id}",
    data.azurerm_subscription.current.subscription_id
  )
  policy_assignment_id = module.assignment_${POLICY_TF_NAME}.id
  exemption_category   = local.${POLICY_TF_NAME}_exemptions["${EXEMPTION_TF_NAME}"].properties.exemptionCategory
  expires_on           = local.${POLICY_TF_NAME}_exemptions["${EXEMPTION_TF_NAME}"].properties.expiresOn
  
  metadata = local.${POLICY_TF_NAME}_exemptions["${EXEMPTION_TF_NAME}"].properties.metadata
}

# Add to outputs (optional):
output "exemption_${EXEMPTION_TF_NAME}" {
  value = var.enable_exemptions ? {
    id                 = module.exemption_${POLICY_TF_NAME}_${EXEMPTION_TF_NAME}[0].id
    name               = module.exemption_${POLICY_TF_NAME}_${EXEMPTION_TF_NAME}[0].name
    exemption_category = module.exemption_${POLICY_TF_NAME}_${EXEMPTION_TF_NAME}[0].exemption_category
    expires_on         = module.exemption_${POLICY_TF_NAME}_${EXEMPTION_TF_NAME}[0].expires_on
  } : null
}
EOF

# Create README for the exemption
echo -e "${GREEN}✓ Creating exemption documentation...${NC}"
README_FILE="${EXEMPTION_DIR}/README.md"
cat > "$README_FILE" << EOF
# Policy Exemptions for ${POLICY_NAME}

## Assignment Scope: ${SCOPE_NAME}

### Active Exemptions

#### ${EXEMPTION_NAME}-exemption
- **Category:** ${CATEGORY}
- **Scope Type:** ${SCOPE_TYPE}
- **Requested By:** ${REQUESTED_BY}
- **Approved By:** ${APPROVED_BY}
- **Expires:** ${EXPIRATION}
- **Ticket:** ${TICKET_NUMBER}

**Description:** ${DISPLAY_NAME}

${DESCRIPTION}

---

## Adding This Exemption to Terraform

1. Update \`main-modular-complete.tf\` with the code from:
   \`${EXEMPTION_NAME}-terraform-snippet.tf\`

2. Update the \`policyAssignmentId\` in the JSON file to match your assignment

3. If this is a resource-level exemption, ensure the resource exists first

4. Deploy:
   \`\`\`bash
   terraform apply -var="enable_exemptions=true"
   \`\`\`

## Review Schedule

- **Created:** $(date -u +"%Y-%m-%d")
- **Next Review:** $(date -u -d "+3 months" +"%Y-%m-%d")
- **Review Frequency:** Quarterly

## Validation Checklist

- [ ] Exemption justified with clear business/technical reason
- [ ] Appropriate category selected (Waiver vs Mitigated)
- [ ] Compensating controls documented (if Mitigated)
- [ ] Approval obtained and documented
- [ ] Expiration date set (if temporary)
- [ ] Most specific scope used
- [ ] Ticket/reference number recorded
EOF

# Summary
echo ""
echo -e "${BLUE}"
echo "╔════════════════════════════════════════════════════════════════════════════╗"
echo "║                    Exemption Created Successfully!                         ║"
echo "╚════════════════════════════════════════════════════════════════════════════╝"
echo -e "${NC}"
echo ""
echo -e "${GREEN}✓ Created:${NC}"
echo "  📄 $EXEMPTION_FILE"
echo "  📄 $TERRAFORM_FILE"
echo "  📄 $README_FILE"
echo ""
echo -e "${YELLOW}⚠ Important Next Steps:${NC}"
echo ""
echo "1️⃣  Review and customize the exemption JSON:"
echo "   ${EXEMPTION_FILE}"
echo ""
echo "2️⃣  Update policyAssignmentId in JSON to match your actual assignment"
echo ""
echo "3️⃣  Copy Terraform code from:"
echo "   ${TERRAFORM_FILE}"
echo "   to your main-modular-complete.tf"
echo ""
echo "4️⃣  If resource-level exemption, ensure the resource exists"
echo ""
echo "5️⃣  Deploy the exemption:"
echo "   terraform apply -var=\"enable_exemptions=true\""
echo ""
echo "6️⃣  Verify exemption was created:"
echo "   az policy exemption show --name ${EXEMPTION_NAME}-exemption \\"
echo "     --resource-group ${SCOPE_NAME}"
echo ""
echo -e "${BLUE}📚 For more information, see EXEMPTIONS.md${NC}"
echo ""