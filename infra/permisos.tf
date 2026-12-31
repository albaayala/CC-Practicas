data "azurerm_user_assigned_identity" "github" {
  name                = "id-github-actions"
  resource_group_name = "rg-tfstate"
}

# Rol propio: solo ejecutar scripts en la VM y leerla.
resource "azurerm_role_definition" "desplegador" {
  name        = "desplegador-${var.nombre}"
  scope       = azurerm_resource_group.principal.id
  description = "Ejecutar scripts de despliegue en la VM de la aplicación"

  permissions {
    actions = [
      "Microsoft.Compute/virtualMachines/read",
      "Microsoft.Compute/virtualMachines/runCommand/action",
    ]
    not_actions = []
  }

  assignable_scopes = [azurerm_resource_group.principal.id]
}

resource "azurerm_role_assignment" "github_desplegador" {
  scope              = azurerm_resource_group.principal.id
  role_definition_id = azurerm_role_definition.desplegador.role_definition_resource_id
  principal_id       = data.azurerm_user_assigned_identity.github.principal_id
  principal_type     = "ServicePrincipal"
}