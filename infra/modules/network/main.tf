resource "azurerm_virtual_network" "red" {
  name                = "vnet-${var.nombre}"
  location            = var.ubicacion
  resource_group_name = var.grupo_recursos
  address_space       = [var.cidr_red]
}

resource "azurerm_subnet" "publica" {
  name                 = "snet-publica"
  resource_group_name  = var.grupo_recursos
  virtual_network_name = azurerm_virtual_network.red.name
  address_prefixes     = [var.cidr_publica]
}

resource "azurerm_subnet" "privada" {
  name                 = "snet-privada"
  resource_group_name  = var.grupo_recursos
  virtual_network_name = azurerm_virtual_network.red.name
  address_prefixes     = [var.cidr_privada]
}

# --- Seguridad: subred pública ---
resource "azurerm_network_security_group" "publica" {
  name                = "nsg-publica-${var.nombre}"
  location            = var.ubicacion
  resource_group_name = var.grupo_recursos

  security_rule {
    name                       = "permitir-ssh-admin"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.ip_admin
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "permitir-app-admin"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = var.puertos_app
    source_address_prefix      = var.ip_admin
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "denegar-resto-entrada"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# --- Seguridad: subred privada ---
resource "azurerm_network_security_group" "privada" {
  name                = "nsg-privada-${var.nombre}"
  location            = var.ubicacion
  resource_group_name = var.grupo_recursos

  security_rule {
    name                       = "permitir-postgres-desde-publica"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5432"
    source_address_prefix      = var.cidr_publica
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "denegar-resto-entrada"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "publica" {
  subnet_id                 = azurerm_subnet.publica.id
  network_security_group_id = azurerm_network_security_group.publica.id
}

resource "azurerm_subnet_network_security_group_association" "privada" {
  subnet_id                 = azurerm_subnet.privada.id
  network_security_group_id = azurerm_network_security_group.privada.id
}

# --- Enrutamiento ---
resource "azurerm_route_table" "publica" {
  name                = "rt-publica-${var.nombre}"
  location            = var.ubicacion
  resource_group_name = var.grupo_recursos

  route {
    name           = "salida-a-internet"
    address_prefix = "0.0.0.0/0"
    next_hop_type  = "Internet"
  }
}

resource "azurerm_route_table" "privada" {
  name                = "rt-privada-${var.nombre}"
  location            = var.ubicacion
  resource_group_name = var.grupo_recursos

  route {
    name           = "sin-salida-a-internet"
    address_prefix = "0.0.0.0/0"
    next_hop_type  = "None"
  }
}

resource "azurerm_subnet_route_table_association" "publica" {
  subnet_id      = azurerm_subnet.publica.id
  route_table_id = azurerm_route_table.publica.id
}

resource "azurerm_subnet_route_table_association" "privada" {
  subnet_id      = azurerm_subnet.privada.id
  route_table_id = azurerm_route_table.privada.id
}