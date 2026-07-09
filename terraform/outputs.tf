output "acr_login_server" {
  description = "acr_login_server"
  value = azurerm_container_registry.acr.login_server
}

output "acr_admin_username" {
  description = "acr_admin_username"
  value = azurerm_container_registry.acr.admin_username
}

output "acr_admin_password" {
  description = "acr_admin_password"
  value = azurerm_container_registry.acr.admin_password
  sensitive = true
}

output "vm_public_ip" {
  description = "vm_public_ip"
  value = azurerm_public_ip.vm.ip_address
}

output "aks_cluster_name" {
  description = "aks_cluster_name"
  value = azurerm_kubernetes_cluster.aks.name
}

output "aks_host" {
  description = "aks_host"
  value     = azurerm_kubernetes_cluster.aks.kube_config[0].host
  sensitive = true
}
