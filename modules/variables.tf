# modules/policy-exemption/variables.tf

variable "name" {
  description = "The name of the policy exemption"
  type        = string
}

variable "display_name" {
  description = "The display name of the policy exemption"
  type        = string
}

variable "description" {
  description = "The description of the policy exemption"
  type        = string
}

variable "scope_type" {
  description = "The type of scope (resource, resource_group, subscription, or management_group)"
  type        = string
  validation {
    condition     = contains(["resource", "resource_group", "subscription", "management_group"], var.scope_type)
    error_message = "scope_type must be one of: resource, resource_group, subscription, management_group"
  }
}

variable "scope_id" {
  description = "The ID of the scope (resource ID, resource group ID, subscription ID, or management group ID)"
  type        = string
}

variable "policy_assignment_id" {
  description = "The ID of the policy assignment to exempt"
  type        = string
}

variable "exemption_category" {
  description = "The category of the exemption (Waiver or Mitigated)"
  type        = string
  validation {
    condition     = contains(["Waiver", "Mitigated"], var.exemption_category)
    error_message = "exemption_category must be either 'Waiver' or 'Mitigated'"
  }
}

variable "expires_on" {
  description = "The expiration date of the exemption (RFC3339 format)"
  type        = string
  default     = null
}

variable "policy_definition_reference_ids" {
  description = "List of policy definition reference IDs to exempt (for initiative assignments)"
  type        = list(string)
  default     = null
}

variable "metadata" {
  description = "Optional metadata object for the exemption"
  type        = any
  default     = null
}