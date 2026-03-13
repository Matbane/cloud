# Projet Terraform — Backend Flask sur Azure

Déploiement automatisé d'une infrastructure Azure comprenant :
- une **VM Ubuntu** hébergeant un backend **Flask** (Gunicorn)
- un **Azure Blob Storage** pour la lecture/écriture de fichiers
- un **NSG** avec règles SSH (22) et Flask (5000)
- une **IP publique statique**

---

## Architecture

```
Internet
   │
   ▼
IP Publique (pip-ubuntu-vm)
   │
   ▼
NSG (port 22 + port 5000)
   │
   ▼
VM Ubuntu 22.04 (Standard_B2ls_v2)
   │  Flask/Gunicorn :5000
   │
   ▼
Azure Blob Storage (logs-and-images)
```

---

## Prérequis

- [Terraform >= 1.5](https://developer.hashicorp.com/terraform/install)
- [Azure CLI](https://learn.microsoft.com/fr-fr/cli/azure/install-azure-cli) connecté (`az login`)
- Une paire de clés SSH disponible (par défaut : `~/.ssh/id_rsa`)

---

## Installation et déploiement

### 1. Cloner le dépôt

```bash
git clone <url-du-repo>
cd terraform
```

### 2. Configurer les variables

Éditez `terraform.tfvars` pour adapter les chemins SSH et valeurs à votre environnement :

```hcl
ssh_public_key_path  = "C:/Users/<votre_user>/.ssh/id_rsa.pub"
ssh_private_key_path = "C:/Users/<votre_user>/.ssh/id_rsa"
```

### 3. Initialiser Terraform

```bash
terraform init
```

### 4. Visualiser le plan

```bash
terraform plan
```

### 5. Déployer l'infrastructure

```bash
terraform apply -auto-approve
```

À la fin, Terraform affiche les outputs :

```
flask_url       = "http://<IP>:5000"
flask_health_url = "http://<IP>:5000/health"
flask_files_url  = "http://<IP>:5000/files"
ssh_command     = "ssh adminuser@<IP>"
```

---

## Configurer la connection string Blob Storage

Après le `apply`, récupérez la connection string :

```bash
az storage account show-connection-string \
  --name $(terraform output -raw storage_account_name) \
  --resource-group rg-terraform-demo \
  --query connectionString -o tsv
```

Sur la VM, injectez-la dans le service :

```bash
sudo systemctl edit flask_app --force
```

Ajoutez :

```ini
[Service]
Environment="AZURE_STORAGE_CONNECTION_STRING=<votre_connection_string>"
Environment="AZURE_STORAGE_CONTAINER=logs-and-images"
```

Puis redémarrez :

```bash
sudo systemctl daemon-reload && sudo systemctl restart flask_app
```

---

## API Flask — Endpoints

| Méthode | Route | Description |
|---------|-------|-------------|
| GET | `/` | Statut du backend |
| GET | `/health` | Santé de l'application |
| GET | `/files` | Lister les fichiers dans le Blob |
| GET | `/files/<nom>` | Lire le contenu d'un fichier |
| POST | `/files/<nom>` | Uploader/écrire un fichier (body = contenu) |
| DELETE | `/files/<nom>` | Supprimer un fichier |
| GET | `/files/<nom>/sas` | Obtenir une URL SAS temporaire (1h, lecture) |

### Exemples de tests

```bash
# Vérifier que Flask tourne
curl http://<IP>:5000

# Uploader un fichier
curl -X POST http://<IP>:5000/files/test.txt -d "Contenu du fichier"

# Lister les fichiers
curl http://<IP>:5000/files

# Lire un fichier
curl http://<IP>:5000/files/test.txt

# Obtenir une URL SAS temporaire
curl http://<IP>:5000/files/test.txt/sas

# Supprimer un fichier
curl -X DELETE http://<IP>:5000/files/test.txt
```

---

## Tests de l'infrastructure

### Accès à l'application

```bash
# Route principale
curl http://$(terraform output -raw public_ip_address):5000

# Route health
curl http://$(terraform output -raw public_ip_address):5000/health
```

### Vérification du Blob Storage via le portail Azure

1. Portail Azure → Comptes de stockage → `stterraform<id>`
2. Conteneurs → `logs-and-images`
3. Vérifiez la présence des fichiers uploadés via l'API

---

## Destruction de l'infrastructure

```bash
terraform destroy -auto-approve
```

> **Attention** : cette commande supprime **toutes** les ressources créées (VM, stockage, réseau, IP).

---

## Structure du projet

```
terraform/
├── main.tf              # Ressources Azure (VM, réseau, stockage, NSG, provisioner)
├── variables.tf         # Déclaration des variables
├── terraform.tfvars     # Valeurs des variables (ne pas versionner les secrets)
├── output.tf            # Outputs (IP, URLs, noms)
├── provider.tf          # Configuration des providers (azurerm, null)
├── flask_app/
│   └── app.py           # Backend Flask avec intégration Blob Storage
└── README.md            # Ce fichier
```

---


