variable "ubicacion" {
  type    = string
  default = "spaincentral"

  validation {
    condition = contains(
      ["spaincentral", "italynorth", "austriaeast", "polandcentral", "francecentral",
      "germanywestcentral", "northeurope", "westeurope", "swedencentral"],
      var.ubicacion
    )
    error_message = "La región debe pertenecer a la Unión Europea (RGPD)."
  }
}

variable "nombre" {
  type    = string
  default = "ccpracticas"
}

variable "ip_admin" {
  type        = string
  description = "Tu IP pública en formato CIDR (x.x.x.x/32)"
}

variable "tamano_vm" {
  type    = string
  default = "Standard_B2ls_v2"
}

variable "usuario_admin" {
  type    = string
  default = "azureuser"
}

variable "clave_ssh_publica" {
  type        = string
  description = "Contenido de tu clave pública SSH"
}