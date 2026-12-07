output "subred_publica_id" {
  value = azurerm_subnet.publica.id
}

output "subred_privada_id" {
  value = azurerm_subnet.privada.id
}

output "nsg_publica_nombre" {
  value = azurerm_network_security_group.publica.name
}