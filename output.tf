output "resource_group_id" {
  description = "ID du groupe de ressources"
  value       = azurerm_resource_group.main.id
}

output "vnet_id" {
  description = "ID du réseau virtuel"
  value       = azurerm_virtual_network.vnet.id
}

output "vnet_guid" {
  description = "GUID du réseau virtuel"
  value       = azurerm_virtual_network.vnet.guid
}

output "public_ip_address" {
  description = "Adresse IP publique de la VM"
  value       = azurerm_public_ip.pip.ip_address
}

output "ssh_command" {
  description = "Commande SSH pour se connecter à la VM"
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.pip.ip_address}"
}

output "storage_account_name" {
  description = "Nom du compte de stockage Azure"
  value       = azurerm_storage_account.storage.name
}

output "storage_container_name" {
  description = "Nom du conteneur Blob"
  value       = azurerm_storage_container.data.name
}

output "storage_endpoint" {
  description = "Endpoint Blob Storage"
  value       = azurerm_storage_account.storage.primary_blob_endpoint
}

output "flask_url" {
  description = "URL publique du backend Flask"
  value       = "http://${azurerm_public_ip.pip.ip_address}:${var.flask_port}"
}

output "flask_health_url" {
  description = "URL de santé du backend Flask"
  value       = "http://${azurerm_public_ip.pip.ip_address}:${var.flask_port}/health"
}

output "flask_files_url" {
  description = "URL de l'API Blob Storage"
  value       = "http://${azurerm_public_ip.pip.ip_address}:${var.flask_port}/files"
}