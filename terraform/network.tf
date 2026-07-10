# Main network for Podman VM
resource "azurerm_virtual_network" "main" {
  name = "vnet-casopractico2"
  address_space = ["10.0.0.0/16"]
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
}

# Subnet for Podman Virtual Machine
resource "azurerm_subnet" "vm" {
  name = "subnet-vm"
  resource_group_name = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes = ["10.0.1.0/24"]
}

# Network Security Group for the Virtual Machine
resource "azurerm_network_security_group" "vm" {
  name = "nsg-vm-casopractico2"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  # Allow Https inbound
  security_rule {
    name = "allow-https-inbound"
    priority = 100
    direction = "Inbound"
    access = "Allow"
    protocol = "Tcp"
    source_port_range = "*"
    destination_port_range = "443"
    source_address_prefix = "Internet"
    destination_address_prefix = "*"
  }

  # Allow Ssh inbound
  security_rule {
    name = "allow-ssh-inbound"
    priority = 110
    direction = "Inbound"
    access = "Allow"
    protocol = "Tcp"
    source_port_range = "*"
    destination_port_range = "22"
    source_address_prefix = "Internet"
    destination_address_prefix = "*"
  }
}

# Network Security Group association to Virtual Machine
resource "azurerm_subnet_network_security_group_association" "vm" {
  subnet_id = azurerm_subnet.vm.id
  network_security_group_id = azurerm_network_security_group.vm.id
}

# Static public Ip for Virtual machine
resource "azurerm_public_ip" "vm" {
  name = "pip-vm-casopractico2"
  resource_group_name = azurerm_resource_group.main.name
  location = azurerm_resource_group.main.location
  allocation_method = "Static"
  sku = "Standard"
}

# Interface
resource "azurerm_network_interface" "vm" {
  name = "nic-vm-casopractico2"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name = "ipcfg-vm"
    subnet_id = azurerm_subnet.vm.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id = azurerm_public_ip.vm.id
  }
}