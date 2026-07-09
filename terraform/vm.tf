resource "azurerm_linux_virtual_machine" "vm" {
  name = "vm-casopractico2"
  resource_group_name = azurerm_resource_group.main.name
  location = azurerm_resource_group.main.location
  size = var.vm_size

  # Ssh user and password
  admin_username = var.vm_admin_username
  admin_password = var.vm_admin_password
  disable_password_authentication = false

  # Virtual Machine connection to the network
  network_interface_ids = [azurerm_network_interface.vm.id]

  # Ubuntu in Podman
  source_image_reference {
    publisher = "Canonical"
    offer = "0001-com-ubuntu-server-jammy"
    sku = "22_04-lts-gen2"
    version = "latest"
  }

  # Hard disk configuration
  os_disk {
    caching = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb = 30
  }
}