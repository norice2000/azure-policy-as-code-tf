# Variables for Complete Modular Policy as Code Configuration with Exemptions

variable "test_resource_group_name" {
  description = "Name of the resource group for testing policies"
  type        = string
  default     = "testresgroup01"
}

variable "enable_enforcement" {
  description = "Enable enforcement mode for all policy assignments (true = enforce, false = audit)"
  type        = bool
  default     = false
}

variable "enable_exemptions" {
  description = "Enable policy exemptions (set to false to deploy without exemptions for initial testing)"
  type        = bool
  default     = false
}

variable "enable_tag_policy" {
  description = "Enable the tag enforcement policy (example policy, disabled by default)"
  type        = bool
  default     = false
}

variable "subscription_id" {
  description = "Azure subscription ID (leave null to use current subscription)"
  type        = string
  default     = null
}
