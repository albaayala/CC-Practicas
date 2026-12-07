output "grupo_recursos" {
  value = azurerm_resource_group.principal.name
}

output "subred_publica_id" {
  value = module.network.subred_publica_id
}

output "ip_publica" {
  value = module.compute.ip_publica
}

output "comando_ssh" {
  value = "ssh ${var.usuario_admin}@${module.compute.ip_publica}"
}