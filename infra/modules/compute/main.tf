resource "azurerm_public_ip" "vm" {
  name                = "pip-${var.nombre}"
  location            = var.ubicacion
  resource_group_name = var.grupo_recursos
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_interface" "vm" {
  name                = "nic-${var.nombre}"
  location            = var.ubicacion
  resource_group_name = var.grupo_recursos

  ip_configuration {
    name                          = "interna"
    subnet_id                     = var.subred_id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vm.id
  }
}

resource "azurerm_linux_virtual_machine" "vm" {
  name                            = "vm-${var.nombre}"
  location                        = var.ubicacion
  resource_group_name             = var.grupo_recursos
  size                            = var.tamano
  custom_data = base64encode(file("${path.module}/cloud-init.yaml"))
  admin_username                  = var.usuario_admin
  network_interface_ids           = [azurerm_network_interface.vm.id]
  disable_password_authentication = true

  admin_ssh_key {
    username   = var.usuario_admin
    public_key = var.clave_ssh_publica
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

resource "azurerm_virtual_machine_data_disk_attachment" "datos" {
  managed_disk_id    = var.disco_datos_id
  virtual_machine_id = azurerm_linux_virtual_machine.vm.id
  lun                = 0
  caching            = "ReadWrite"
}