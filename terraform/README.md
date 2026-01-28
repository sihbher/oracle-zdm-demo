# Oracle ZDM Service Host - Terraform Deployment

Este deployment usa una arquitectura modular con archivos separados para cada tipo de recurso, siguiendo las mejores prácticas de Azure y Terraform.

## Estructura de Archivos

```
terraform/
├── versions.tf          # Configuración de Terraform y providers
├── data.tf              # Data sources para recursos existentes (RG, VNet)
├── main.tf              # Configuración principal y locals
├── variables.tf         # Definiciones de variables
├── subnet.tf            # Subnet para ZDM VM
├── nsg.tf               # Network Security Group y reglas
├── public-ip.tf         # Public IP address
├── vm.tf                # VM, NIC, y data disk
├── vm-extension.tf      # VM Extension para setup inicial
├── outputs.tf           # Outputs del deployment
├── terraform.tfvars.example  # Ejemplo de valores para variables
└── scripts/
    └── zdm-setup.sh     # Script de configuración inicial
```

## Enfoque de Deployment

### Deployment Incremental

Este código asume que **ya existen** los siguientes recursos:
- **Resource Group**: Donde se desplegarán todos los recursos
- **Virtual Network**: Red virtual que contendrá la subnet de ZDM

### Recursos que se Crean

1. **Subnet** (`subnet.tf`)
   - Subnet dedicada para la VM de ZDM
   - Se crea dentro de la VNet existente

2. **Network Security Group** (`nsg.tf`)
   - NSG con reglas de seguridad
   - Permite SSH desde IPs autorizadas
   - Permite puertos Oracle para Data Guard (1521, 1522)
   - Permite todo el tráfico outbound

3. **Public IP** (`public-ip.tf`)
   - IP pública estática para acceso SSH
   - SKU Standard

4. **Virtual Machine** (`vm.tf`)
   - Oracle Linux 8 VM
   - Network Interface con IP privada y pública
   - OS Disk (Premium SSD)
   - Data Disk para software ZDM (128 GB)
   - Configuración SSH key only

5. **VM Extension** (`vm-extension.tf`)
   - Custom Script Extension
   - Formatea y monta el data disk en `/u01`
   - Crea estructura de directorios para ZDM

## Uso

### Pre-requisitos

1. **Recursos Existentes**:
   ```bash
   # Resource Group debe existir
   az group show --name <resource-group-name>
   
   # VNet debe existir
   az network vnet show --resource-group <rg-name> --name <vnet-name>
   ```

2. **SSH Key**:
   ```bash
   # Generar SSH key si no existe
   ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa
   ```

### Deployment

1. **Inicializar Terraform**:
   ```bash
   terraform init
   ```

2. **Crear archivo de variables** (basado en `terraform.tfvars.example`):
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Editar terraform.tfvars con tus valores
   ```

3. **Plan**:
   ```bash
   terraform plan
   ```

4. **Apply**:
   ```bash
   terraform apply
   ```

### Variables Importantes

| Variable | Descripción | Default |
|----------|-------------|---------|
| `resource_group_name` | Nombre del RG existente | `rg-zdm-service-host` |
| `vnet_name` | Nombre de la VNet existente | `vnet-zdm` |
| `subnet_address_prefix` | Rango IP para la subnet | `10.2.1.0/24` |
| `vm_size` | Tamaño de la VM | `Standard_D4s_v3` |
| `admin_username` | Usuario administrador | `zdmadmin` |
| `ssh_public_key_path` | Ruta a SSH public key | `~/.ssh/id_rsa.pub` |
| `allowed_ssh_sources` | IPs permitidas para SSH | `["0.0.0.0/0"]` |

## Post-Deployment

Después del deployment exitoso:

1. **Conectar a la VM**:
   ```bash
   # Obtengo la IP pública
   terraform output ssh_connection_command
   
   # O manualmente
   ssh zdmadmin@<public-ip>
   ```

2. **Verificar montaje del data disk**:
   ```bash
   df -h | grep /u01
   ls -la /u01/
   ```

3. **Descargar software ZDM**:
   - Ir a: https://www.oracle.com/database/technologies/rac/zdm-downloads.html
   - Descargar la versión más reciente
   - Subir a `/u01/software/` en la VM

4. **Instalar ZDM**:
   ```bash
   cd /u01/software
   unzip zdm21.*.zip -d /u01/zdm
   cd /u01/zdm
   ./zdminstall.sh setup oraclehome=/u01/zdm/base
   ```

## Seguridad

### Para Desarrollo
- SSH permitido desde cualquier IP (`0.0.0.0/0`)
- Public IP para fácil acceso

### Para Producción (Recomendaciones)
1. Cambiar `allowed_ssh_sources` a IPs específicas
2. Considerar usar Azure Bastion en lugar de Public IP
3. Habilitar JIT (Just-In-Time) VM access
4. Habilitar Azure Disk Encryption
5. Usar Azure Key Vault para secretos

## Troubleshooting

### VM Extension falla
```bash
# Ver logs de la extensión
ssh zdmadmin@<ip>
sudo cat /var/log/zdm-setup.log
```

### Data disk no está montado
```bash
# Verificar el disco
lsblk

# Montar manualmente si es necesario
sudo mount /dev/sdc1 /u01
```

### Terraform Errors

- **"Resource already exists"**: Verifica que los nombres de recursos no estén duplicados
- **"Network not found"**: Verifica que la VNet existe y el nombre es correcto
- **"Subnet conflict"**: Verifica que el rango de subnet no se sobrelape con otros

## Limpieza

Para eliminar todos los recursos:

```bash
terraform destroy
```

**Nota**: Esto NO eliminará el Resource Group ni la VNet (ya que son recursos existentes referenciados via data sources).

## Referencias

- [Oracle ZDM Documentation](https://docs.oracle.com/en/database/oracle/zero-downtime-migration/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Azure VM Best Practices](https://learn.microsoft.com/en-us/azure/virtual-machines/linux/tutorial-manage-vm)
