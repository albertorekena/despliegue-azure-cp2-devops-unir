variable "subscription_id" {
  description = "subscription_id"
  type = string
}

variable "location" {
  description = "location"
  type = string
  default = "swedencentral"
}

variable "resource_group_name" {
  description = "resource_group_name"
  type = string
  default = "rg-casopractico2"
}

variable "acr_name" {
  description = "acr_name"
  type = string
}

variable "vm_admin_username" {
  description = "vm_admin_username"
  type = string
  default = "adminuser"
}

variable "vm_admin_password" {
  description = "vm_admin_password"
  type = string
  sensitive = true
}

variable "vm_size" {
  description = "vm_size"
  type = string
  default = "Standard_B2s_v2"
}