# ── Groupe de ressources ────────────────────────────────────────────────────
variable "resource_group_name" {
  description = "Nom du groupe de ressources Azure"
  type        = string
  default     = "rg-terraform-demo"
}

variable "location" {
  description = "Région Azure pour le déploiement"
  type        = string
  default     = "France Central"
}

# ── Réseau ──────────────────────────────────────────────────────────────────
variable "vnet_name" {
  description = "Nom du réseau virtuel"
  type        = string
  default     = "vnet-demo"
}

variable "vnet_address_space" {
  description = "Espace d'adressage du VNet"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

# ── Machine Virtuelle ───────────────────────────────────────────────────────
variable "vm_size" {
  description = "Taille de la VM Azure"
  type        = string
  default     = "Standard_B2ls_v2"
}

variable "admin_username" {
  description = "Nom d'utilisateur administrateur SSH"
  type        = string
  default     = "adminuser"
}

variable "ssh_public_key_path" {
  description = "Chemin local vers la clé publique SSH"
  type        = string
  default     = "C:/Users/madji/.ssh/id_rsa.pub"
}

variable "ssh_private_key_path" {
  description = "Chemin local vers la clé privée SSH (pour les provisioners)"
  type        = string
  default     = "C:/Users/madji/.ssh/id_rsa"
}

# ── Stockage ────────────────────────────────────────────────────────────────
variable "storage_container_name" {
  description = "Nom du conteneur Blob Storage"
  type        = string
  default     = "logs-and-images"
}

variable "flask_port" {
  description = "Port d'écoute de l'application Flask"
  type        = number
  default     = 5000
}