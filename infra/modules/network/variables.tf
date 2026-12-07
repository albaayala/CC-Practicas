variable "nombre" {
  type        = string
  description = "Prefijo para los nombres de los recursos"
}

variable "ubicacion" {
  type = string
}

variable "grupo_recursos" {
  type = string
}

variable "cidr_red" {
  type    = string
  default = "10.0.0.0/16"
}

variable "cidr_publica" {
  type    = string
  default = "10.0.1.0/24"
}

variable "cidr_privada" {
  type    = string
  default = "10.0.2.0/24"
}

variable "ip_admin" {
  type        = string
  description = "IP (en formato CIDR, p. ej. 1.2.3.4/32) autorizada a entrar"
}

variable "puertos_app" {
  type        = list(string)
  description = "Puertos de la aplicación que se abren solo a ip_admin"
  default     = ["8000", "8001", "8002"]
}