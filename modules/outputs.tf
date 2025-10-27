# modules/policy-exemption/outputs.tf

output "id" {
  description = "The ID of the policy exemption"
  value       = local.exemption_id
}

output "name" {
  description = "The name of the policy exemption"
  value       = var.name
}

output "exemption_category" {
  description = "The category of the exemption"
  value       = var.exemption_category
}

output "expires_on" {
  description = "The expiration date of the exemption"
  value       = var.expires_on
}