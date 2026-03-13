# ── Groupe de ressources ───────────────────────────────────────────────────
resource_group_name = "rg-terraform-demo"
location            = "France Central"

# ── Réseau ────────────────────────────────────────────────────────────────
vnet_name          = "vnet-terraform"
vnet_address_space = ["10.0.0.0/16"]

# ── Machine Virtuelle ─────────────────────────────────────────────────────
vm_size              = "Standard_B2ls_v2"
admin_username       = "adminuser"
ssh_public_key_path  = "C:/Users/madji/.ssh/id_rsa.pub"
ssh_private_key_path = "C:/Users/madji/.ssh/id_rsa"

# ── Stockage ──────────────────────────────────────────────────────────────
storage_container_name = "logs-and-images"
flask_port             = 5000
