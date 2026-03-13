# Création du Groupe de Ressources
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
}

# 1. Création du Réseau Virtuel
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-terraform"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
}

# 2. Création du Sous-réseau (C'est ce bloc qui vous manque !)
resource "azurerm_subnet" "internal" {
  name                 = "snet-internal"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# 1. Création d'une IP Publique
resource "azurerm_public_ip" "pip" {
  name                = "pip-ubuntu-vm"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# 2. Mise à jour de la carte réseau (NIC) pour inclure l'IP Publique
resource "azurerm_network_interface" "nic" {
  name                = "nic-ubuntu-01"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.internal.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id # Liaison ici
  }
}

# 3. Création de la Machine Virtuelle Linux (Ubuntu 22.04 LTS)
resource "azurerm_linux_virtual_machine" "vm" {
  name                = "vm-ubuntu-prod"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  size                = "Standard_B2ls_v2" 
  admin_username      = "adminuser"
  network_interface_ids = [
    azurerm_network_interface.nic.id,
  ]

  # Configuration du disque système
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  # Image Ubuntu (Version 22.04 LTS)
  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }

  # Authentification par clé SSH (Plus sécurisé)
  admin_ssh_key {
    username   = "adminuser"
    public_key = file("C:/Users/madji/.ssh/id_rsa.pub") # Chemin vers votre clé publique locale
  }
}
# 1. Création du Groupe de Sécurité Réseau (NSG)
resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-ubuntu-ssh"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  # Règle pour autoriser le SSH (Port 22)
  security_rule {
    name                       = "AllowSSH"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*" # Pour plus de sécurité, mettez votre IP publique ici
    destination_address_prefix = "*"
  }

  # Règle pour exposer le backend Flask (Port 5000)
  security_rule {
    name                       = "AllowFlask"
    priority                   = 1002
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5000"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# 2. Association du NSG à l'interface réseau (NIC)
resource "azurerm_network_interface_security_group_association" "example" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# 1. Création du Compte de Stockage
resource "azurerm_storage_account" "storage" {
  name                     = "stterraform${random_string.unique.result}" # Nom unique
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS" # Local Redundant Storage (Économique)

  # Sécurité : TLS 1.2+ (https_only activé par défaut dans provider v4)
  min_tls_version           = "TLS1_2"
  
  # Restriction d'accès public au compte lui-même
  public_network_access_enabled = true 
}

# 2. Création d'un Conteneur (équivalent d'un dossier racine)
resource "azurerm_storage_container" "data" {
  name                  = "logs-and-images"
  storage_account_name  = azurerm_storage_account.storage.name
  container_access_type = "private" # "private" = Pas d'accès anonyme via URL
}

# Générateur de nom aléatoire pour éviter les conflits de nommage Azure
resource "random_string" "unique" {
  length  = 6
  special = false
  upper   = false
}
# Récupérer les infos sur votre session Azure actuelle
data "azurerm_client_config" "current" {}

# Assigner le rôle "Storage Blob Data Contributor" à votre utilisateur
resource "azurerm_role_assignment" "sba_role" {
  scope                = azurerm_storage_account.storage.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
}

# ─── Déploiement du backend Flask ───────────────────────────────────────────
resource "null_resource" "flask_deploy" {
  depends_on = [
    azurerm_linux_virtual_machine.vm,
    azurerm_network_interface_security_group_association.example,
  ]

  connection {
    type        = "ssh"
    user        = "adminuser"
    private_key = file("C:/Users/madji/.ssh/id_rsa")
    host        = azurerm_public_ip.pip.ip_address
  }

  # Copie de l'application Flask sur la VM
  provisioner "file" {
    source      = "${path.module}/flask_app/app.py"
    destination = "/home/adminuser/app.py"
  }

  # Installation des dépendances, création du service systemd et démarrage
  provisioner "remote-exec" {
    inline = [
      "sudo apt-get update -y",
      "sudo apt-get install -y python3-pip python3-venv",
      "mkdir -p /home/adminuser/flask_app",
      "mv /home/adminuser/app.py /home/adminuser/flask_app/app.py",
      "python3 -m venv /home/adminuser/flask_app/venv",
      "/home/adminuser/flask_app/venv/bin/pip install --quiet flask gunicorn azure-storage-blob",
      # Injecter la connection string Blob Storage dans le service systemd
      "CONN_STR=$(az storage account show-connection-string --name $(cat /tmp/storage_name) --resource-group ${var.resource_group_name} --query connectionString -o tsv 2>/dev/null || echo '') ; sudo bash -c 'printf \"[Unit]\\nDescription=Flask Backend\\nAfter=network.target\\n\\n[Service]\\nUser=adminuser\\nWorkingDirectory=/home/adminuser/flask_app\\nEnvironment=AZURE_STORAGE_CONNECTION_STRING='\"$CONN_STR\"'\\nEnvironment=AZURE_STORAGE_CONTAINER=${var.storage_container_name}\\nExecStart=/home/adminuser/flask_app/venv/bin/gunicorn --bind 0.0.0.0:${var.flask_port} app:app\\nRestart=always\\n\\n[Install]\\nWantedBy=multi-user.target\\n\" > /etc/systemd/system/flask_app.service'",
      "sudo systemctl daemon-reload",
      "sudo systemctl enable flask_app",
      "sudo systemctl start flask_app",
      "sleep 3",
      "sudo systemctl status flask_app --no-pager"
    ]
  }
}