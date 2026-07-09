# Aks Cluster with only one worker
resource "azurerm_kubernetes_cluster" "aks" {
  name = "aks-casopractico2"
  resource_group_name = azurerm_resource_group.main.name
  location = azurerm_resource_group.main.location
  # Unique DNS prefix for the Cluster Server Api
  dns_prefix = "aks-cp2"

  default_node_pool {
    name = "default"
    node_count = 1
    vm_size = "Standard_B2s_v2"
  }

  # Identity management by Azure
  identity {
    type = "SystemAssigned"
  }
}

# Permissions for Aks
resource "azurerm_role_assignment" "aks_acr_pull" {
  principal_id = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
  role_definition_name = "AcrPull"
  scope = azurerm_container_registry.acr.id
  skip_service_principal_aad_check = true
}
