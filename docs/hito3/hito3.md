# Documentación hito 3

Para este hito, se ha realizado la infraestrucutura con Terraform en la nube. De esta forma, el directorio aprovisiona en **Microsoft Azure** (subscripción *Azure for Stuents*) la infraestrucutura que aloja la aplicación del proyecto: red, computo y persistencia, con el estado de Terraform guardado de forma remota y segura. Inclyue el experimeinto guiado del **patrón Reconciler**, detención y correción de deriva, y la verificación de apagado.


## 1. Diseño de la infraestrutura

Se ha usado:
- Región: `spaincentral`
- Máquina: `Standard_B2ls_v2`, la serie B v2 con 2 vCPu, elegida por su bajo coste para ahorrar crédito.

| Capa | Recusrsos | Módulo |
| --- | --- | --- |
| Red | Red virtual `10.0.0.0/16`, subred pública `10.0.1.0/24`, subred privada `10.0.2.0/24`, dos grupos de seguridad (NSG) y dos tablas  de enrutamiento | `modules/network` |
| Cómputo | Máquina virtual Linux (Ubuntun 24.04 LTS), interfaz de red e IP pública estática | `modules/compute` |
| Persistencia | Disco gestionado de 16 GB (almacenamiento en bloque), unido a la máquina | `modules/storage` |

En total son 17 recursos gestionados por Terraform: 12 de la capa de red (incluyendo el grupo de recursos) y 5 de cómputo y persistencia.

De esta forma nos ha quedado como resultados de este hito los siguiente ficheros y carpetas:

```
infra/
  |--- providers.tf # versión de Terraform, proveedor azurerm y backend remoto
  |--- variables.tf
  |--- main.tf      # grupo de recususo y llamada a lso tres módulos
  |--- outputs.tf   # IP pública y comando SSH
  |--- terraform.tfvars.example
  |--- modules/
        |--- network/
        |--- compute/
        |--- storage/
```

### Seguridad de la red (mínimo privilegio)

- NSG de la subred pública: solo permite SSH (22) y los puertos de la aplicación (8000, 8001 y 8002) desde la IP del administrador, el resto del tráfico entrante se  deniega.
- NSG de la subred privada: solo acepta PostgreSQL (5432) desde la subred pública, todo lo demás se niega.
- Tablas de enrutamiento: la subred pública sale a Internet, la privada no tiene salida.
- Acceso a la máquina: solo con clave SSH, la autenticación por contraseña está desactivada.

La subred privada queda declarada y vacía, en este diseño las bases de datos son contenedores dentro de la máquina, y la subred documenta dónde irían con  una base de datos gestionada.

## 2. Estado remoto y bloqueo

El estado de Terraform contiene datos sensibles, así que no se guarda en el portátil. Se almacena en una cuenta de Azure Storage, con el backend `azurerm`:

```hcl
backend "azurerm" {
  resource_group_name  = "rg-tfstate"
  storage_account_name = "<cuenta-de-almacenamiento>"
  container_name       = "tfstate"
  key                  = "cc-practicas.tfstate"
}
```

- Bloqueo de estado: el backend `azurerm` bloquea el estado mientras se ejecuta una operación, y evita que dos `apply` simultáneos lo corrompan. Se aprecia en las trazas como `Acquiring state lock` y `Releasing state lock`.
- Autenticación: Terraform usa la sesión de `az login`. No hay claves en ningún archivo.
- Arranque (bootstrap): la cuenta de almacenamiento no puede crearla el propio Terraform que va a guardar su estado dentro de ella, así que se crea una vez con la CLI de Azure, en un grupo de recursos aparte (`rg-tfstate`). Eso garantiza que un `terraform destroy` nunca borra el estado.

```bash
az group create --name rg-tfstate --location spaincentral
az storage account create --name <cuenta-de-almacenamiento> --resource-group rg-tfstate \
  --location spaincentral --sku Standard_LRS --min-tls-version TLS1_2 --allow-blob-public-access false
az storage container create --name tfstate --account-name <cuenta-de-almacenamiento> --auth-mode key
```

La cuenta tiene acceso público a blobs desactivado, TLS 1.2 como mínimo y cifrado en reposo.

## 3. Gestión de secretos

- Todos los valores sensibles son variables (`ip_admin`, `clave_ssh_publica`) y se dan en `terraform.tfvars`, que está excluido del repositorio en `.gitignore` junto con `*.tfstate`, `.terraform/` y los planes guardados. En el repositorio solo hay un `terraform.tfvars.example` con valores de relleno.
- El identificador de suscripción se pasa por la variable de entorno `ARM_SUBSCRIPTION_ID`, nunca escrito en el código.
- `.terraform.lock.hcl` sí se versiona, para fijar la versión del proveedor.
- Las contraseñas y el secreto JWT de la aplicación se generan en la máquina al desplegar y no pasan por Git.

## 4. Cómo desplegar

```bash
az login
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
cd infra
cp terraform.tfvars.example terraform.tfvars   # rellenar ip_admin y clave_ssh_publica
terraform init
terraform plan
terraform apply
```

Una vez creada la máquina se accede por SSH, se monta el disco de datos en `/datos`, se instala Docker con sus datos en ese disco y se levanta la aplicación con `docker compose up -d` (imágenes y `compose.yaml` del hito 2).

## 5. Experimento del patrón Reconciler


El patrón Reconciler consiste en comparar de forma continua el estado deseado (declarado en código) con el estado real (observado en la nube) y corregir la diferencia. Terraform lo implementa en el ciclo `plan` / `apply`.

### Fase 1: estado deseado

Tras aplicar el código, `terraform plan` confirma que la infraestructura real coincide con la declarada:

```
No changes. Your infrastructure matches the configuration.
```

Trazas: [`01-estado-deseado.txt`](../docs/hito3/01-estado-deseado.txt) y [`01-recursos.txt`](../docs/hito3/01-recursos.txt) (los 17 recursos del estado).

| Captura | |
|---|---|
| Despliegue de la capa de cómputo y persistencia: `Apply complete! Resources: 5 added` | ![apply inicial](../docs/imgs/hito3/primer_apply.png) |
| Recursos del grupo `rg-ccpracticas` en el portal | ![recursos](../docs/imgs/hito3/grupos_ccpracticas.png) |
| `terraform plan` sin diferencias | ![sin cambios](../docs/imgs/hito3/reconciliacion.png) |

### Fase 2: inducción de deriva

Desde el portal web de Azure se modifica a mano la regla `permitir-ssh-admin` del grupo `nsg-publica-ccpracticas`: el *origen* pasa de la IP del administrador a *cualquiera* (`Any`), lo que deja el puerto 22 abierto a Internet.

| Antes | Después |
|---|---|
| ![reglas antes](../docs/imgs/hito3seguridad_antes.png) | ![reglas después](../docs/imgs/hito3/seguridad_despues_2.png) |
| ![regla antes](../docs/imgs/hito3/seguridad_antes1.png) | ![regla después](../docs/imgs/hito3/seguridad_despues.png) |

### Fase 3: observación

`terraform plan` detecta la discrepancia entre lo declarado y lo observado ([`02-plan-con-deriva.txt`](../docs/hito3/02-plan-con-deriva.txt)):

```
  # module.network.azurerm_network_security_group.publica will be updated in-place
  ~ resource "azurerm_network_security_group" "publica" {
      ~ security_rule = [
          - {
              - name                   = "permitir-ssh-admin"
              - source_address_prefix  = "*"
              ...
          + {
              + name                   = "permitir-ssh-admin"
              + source_address_prefix  = "x.x.x.x/32"
              ...
Plan: 0 to add, 1 to change, 0 to destroy.
```

El recurso afectado es el grupo de seguridad. Terraform trata `security_rule` como un conjunto, por lo que muestra todas las reglas como retiradas y vueltas a añadir. La diferencia real está en `permitir-ssh-admin`: el valor observado es `"*"` y el deseado, la IP del administrador.

| | |
|---|---|
| ![plan, resumen](../docs/imgs/hito3/plan_1_cambio.png) | ![plan, regla afectada](../docs/imgs/hito3/plan_cambio.png) |

### Fase 4: reconciliación

`terraform apply` corrige el recurso y devuelve la infraestructura al estado definido en el código ([`03-reconciliacion.txt`](../docs/hito3/03-reconciliacion.txt)):

```
module.network.azurerm_network_security_group.publica: Modifications complete after 4s
Apply complete! Resources: 0 added, 1 changed, 0 destroyed.
```

Un nuevo `terraform plan` vuelve a mostrar `No changes` ([`04-sin-deriva.txt`](../docs/hito3/04-sin-deriva.txt)).

| | |
|---|---|
| ![apply](../docs/imgs/hito3/cambios_apply.png) | ![sin cambios](../docs/imgs/hito3/reconcilicacion.png) |

## 6. Verificación de apagado (*teardown*)

La infraestructura se destruye al terminar para que no genere costes fuera de las horas de laboratorio ([`05-destroy.txt`](../docs/hito3/05-destroy.txt)):

```
Destroy complete! Resources: 17 destroyed.
```

Después se comprueba que el grupo de recursos ya no existe ([`06-verificacion.txt`](../docs/hito3/06-verificacion.txt)):

```
ERROR: (ResourceGroupNotFound) Resource group 'rg-ccpracticas' could not be found.
```

| | |
|---|---|
| ![destroy](../docs/imgs/hito3/destroy1.png) | ![verificación](../docs/imgs/hito3/destroy2.png) |
| ![grupos tras destroy](../docs/imgs/hito3/gruporecursos.png) | |

En el portal solo quedan `rg-tfstate` (el estado remoto, creado a propósito fuera de Terraform) y `NetworkWatcherRG`, que crea Azure automáticamente para cada región con redes y no tiene coste.

## 7. Limitaciones conocidas

- El almacén del estado se crea con la CLI de Azure, fuera de Terraform. Se elimina manualmente al finalizar la práctica.
- Los contenedores se desplegaron dentro de la máquina de forma manual por SSH. Automatizarlo con `cloud-init` es una mejora pendiente.
- La subred privada está reservada para una futura base de datos gestionada y no aloja recursos todavía.
- Las reglas de acceso dependen de una IP fija del administrador: si cambia, hay que actualizar `ip_admin` y aplicar de nuevo.
