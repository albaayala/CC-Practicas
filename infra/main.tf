resource "azurerm_resource_group" "principal" {
  name     = "rg-${var.nombre}"
  location = var.ubicacion
}

module "network" {
  source         = "./modules/network"
  nombre         = var.nombre
  ubicacion      = var.ubicacion
  grupo_recursos = azurerm_resource_group.principal.name
  ip_admin       = var.ip_admin
}

module "storage" {
  source         = "./modules/storage"
  nombre         = var.nombre
  ubicacion      = var.ubicacion
  grupo_recursos = azurerm_resource_group.principal.name
}

module "compute" {
  source            = "./modules/compute"
  nombre            = var.nombre
  ubicacion         = var.ubicacion
  grupo_recursos    = azurerm_resource_group.principal.name
  subred_id         = module.network.subred_publica_id
  tamano            = var.tamano_vm
  usuario_admin     = var.usuario_admin
  clave_ssh_publica = var.clave_ssh_publica
  disco_datos_id    = module.storage.disco_id
}