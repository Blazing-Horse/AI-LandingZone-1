data "azurerm_resource_group" "this" {
  name = var.resource_group_name
}

resource "azurerm_virtual_network" "this" {
  name                = "vnet-${var.resource_group_name}"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.this.name
  address_space       = ["10.20.0.0/16"]
}

resource "azurerm_subnet" "this" {
  name                            = "snet-1"
  virtual_network_name            = azurerm_virtual_network.this.name
  resource_group_name             = data.azurerm_resource_group.this.name
  address_prefixes                = ["10.20.0.0/24"]
  default_outbound_access_enabled = false

}

resource "azurerm_public_ip" "this" {
  name                = "pip-${data.azurerm_resource_group.this.name}"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.this.name
  sku                 = "Standard"
  allocation_method   = "Static"
}

resource "azurerm_network_interface" "this" {
  name                = "nic-vm1"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.this.name
  ip_configuration {
    name                          = "ipConfig-nic-vm1"
    public_ip_address_id          = azurerm_public_ip.this.id
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.20.0.4"
    subnet_id                     = azurerm_subnet.this.id
  }
}

resource "azurerm_linux_virtual_machine" "this" {
  name                            = "vm-1"
  location                        = var.location
  resource_group_name             = data.azurerm_resource_group.this.name
  network_interface_ids           = [azurerm_network_interface.this.id]
  admin_username                  = "azureuser"
  admin_password                  = "1234:Nwkjgekj"
  size                            = "Standard_D2als_v6"
  disable_password_authentication = false

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
  }
  source_image_reference {
    publisher = "almalinux"
    offer     = "almalinux-x86_64"
    sku       = "9-gen2"
    version   = "latest"
  }
}

resource "azurerm_network_security_group" "this" {
  name                = "nsg-vnet-${data.azurerm_resource_group.this.name}"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.this.name

  security_rule {
    name                       = "allow-https-cloudflare"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_port_ranges    = ["80", "443"]
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "allow-ssh"
    priority                   = 210
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "31.94.68.102"
    source_port_range          = "*"
    destination_port_ranges    = ["22", "2083", "2087"]
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "this" {
  subnet_id                 = azurerm_subnet.this.id
  network_security_group_id = azurerm_network_security_group.this.id
}

resource "azurerm_recovery_services_vault" "this" {
  name                = "rsv-${data.azurerm_resource_group.this.name}"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.this.name
  sku                 = "Standard"
  storage_mode_type   = "LocallyRedundant"
  soft_delete_enabled = false
}

resource "azurerm_backup_policy_vm" "this" {
  name                = "daily-30"
  recovery_vault_name = azurerm_recovery_services_vault.this.name
  resource_group_name = data.azurerm_resource_group.this.name

  backup {
    frequency = "Daily"
    time      = "23:00"
  }

  retention_daily {
    count = 30
  }

}

resource "azurerm_backup_protected_vm" "this" {
  resource_group_name = data.azurerm_resource_group.this.name
  recovery_vault_name = azurerm_recovery_services_vault.this.name
  source_vm_id        = azurerm_linux_virtual_machine.this.id
  backup_policy_id    = azurerm_backup_policy_vm.this.id
}

resource "azurerm_managed_disk" "this" {
  name                 = "disk-data-${azurerm_linux_virtual_machine.this.name}"
  location             = var.location
  resource_group_name  = data.azurerm_resource_group.this.name
  storage_account_type = "Standard_LRS"
  disk_size_gb         = var.data_disk_size_gb
  create_option        = "Empty"
}

resource "azurerm_virtual_machine_data_disk_attachment" "this" {
  managed_disk_id    = azurerm_managed_disk.this.id
  virtual_machine_id = azurerm_linux_virtual_machine.this.id
  lun                = 0
  caching            = "ReadOnly"
}
removed {
  from = azurerm_resource_group.this
  lifecycle {
    destroy = false
  }
}
