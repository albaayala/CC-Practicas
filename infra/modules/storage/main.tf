resource "azurerm_managed_disk" "datos" {
  name                 = "disk-datos-${var.nombre}"
  location             = var.ubicacion
  resource_group_name  = var.grupo_recursos
  storage_account_type = "StandardSSD_LRS"
  create_option        = "Empty"
  disk_size_gb         = var.tamano_gb
}