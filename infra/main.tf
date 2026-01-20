# Azure Container Apps Infrastructure with Terraform
# Deploys: Container Registry, Container Apps Environment, Backend & Frontend Apps, PostgreSQL

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.85"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }

  # Configure backend for remote state (uncomment and configure for your environment)
  # backend "azurerm" {
  #   resource_group_name  = "rg-terraform-state"
  #   storage_account_name = "stterraformstate"
  #   container_name       = "tfstate"
  #   key                  = "boilerplate.tfstate"
  # }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

# Variables
variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "westus2"
}

variable "base_name" {
  description = "Base name for resources"
  type        = string
  default     = "boilerplate"
}

variable "image_tag" {
  description = "Container image tag"
  type        = string
  default     = "latest"
}

variable "postgres_password" {
  description = "PostgreSQL administrator password"
  type        = string
  sensitive   = true
  default     = null
}

variable "secret_key" {
  description = "JWT secret key"
  type        = string
  sensitive   = true
  default     = null
}

variable "backend_source_path" {
  description = "Path to backend source code"
  type        = string
  default     = "../backend"
}

variable "frontend_source_path" {
  description = "Path to frontend source code"
  type        = string
  default     = "../frontend"
}

variable "skip_image_build" {
  description = "Skip building and pushing container images (use if images already exist)"
  type        = bool
  default     = false
}

# Local variables
locals {
  env_suffix      = var.environment == "prod" ? "" : "-${var.environment}"
  resource_prefix = "${var.base_name}${local.env_suffix}"

  # Generate passwords if not provided
  postgres_password = var.postgres_password != null ? var.postgres_password : random_password.postgres.result
  secret_key        = var.secret_key != null ? var.secret_key : random_password.jwt_secret.result

  # Environment-specific settings
  is_prod = var.environment == "prod"

  backend_cpu    = local.is_prod ? 1.0 : 0.5
  backend_memory = local.is_prod ? "2Gi" : "1Gi"

  frontend_cpu    = local.is_prod ? 0.5 : 0.25
  frontend_memory = local.is_prod ? "1Gi" : "0.5Gi"

  min_replicas = local.is_prod ? 2 : 1
  max_replicas = local.is_prod ? 10 : 3

  common_tags = {
    Environment = var.environment
    Project     = "Boilerplate"
    ManagedBy   = "Terraform"
  }
}

# Random passwords
resource "random_password" "postgres" {
  length  = 24
  special = false
}

resource "random_password" "jwt_secret" {
  length  = 64
  special = false
}

# Resource Group
resource "azurerm_resource_group" "main" {
  name     = "rg-${local.resource_prefix}"
  location = var.location
  tags     = local.common_tags
}

# Container Registry (shared across environments, only create in dev)
resource "azurerm_container_registry" "main" {
  count               = var.environment == "dev" ? 1 : 0
  name                = "${var.base_name}cr"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = true
  tags                = local.common_tags
}

# Log Analytics Workspace
resource "azurerm_log_analytics_workspace" "main" {
  name                = "log-${local.resource_prefix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.common_tags
}

# Container Apps Environment
resource "azurerm_container_app_environment" "main" {
  name                       = "cae-${local.resource_prefix}"
  location                   = azurerm_resource_group.main.location
  resource_group_name        = azurerm_resource_group.main.name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
  # Note: zone_redundancy_enabled requires infrastructure_subnet_id
  # zone_redundancy_enabled = local.is_prod
  tags                       = local.common_tags
}

# PostgreSQL Flexible Server
resource "azurerm_postgresql_flexible_server" "main" {
  name                   = "psql-${local.resource_prefix}"
  resource_group_name    = azurerm_resource_group.main.name
  location               = azurerm_resource_group.main.location
  version                = "16"
  administrator_login    = "pgadmin"
  administrator_password = local.postgres_password
  zone                   = local.is_prod ? "1" : null

  storage_mb = local.is_prod ? 131072 : 32768

  sku_name = local.is_prod ? "GP_Standard_D2s_v3" : "B_Standard_B1ms"

  backup_retention_days        = local.is_prod ? 30 : 7
  geo_redundant_backup_enabled = local.is_prod

  tags = local.common_tags

  lifecycle {
    ignore_changes = [
      zone,
      high_availability[0].standby_availability_zone
    ]
  }
}

# PostgreSQL High Availability (production only)
resource "azurerm_postgresql_flexible_server_configuration" "main" {
  count     = local.is_prod ? 1 : 0
  name      = "azure.extensions"
  server_id = azurerm_postgresql_flexible_server.main.id
  value     = "PG_TRGM,BTREE_GIST"
}

# PostgreSQL Database
resource "azurerm_postgresql_flexible_server_database" "main" {
  name      = "knowledge_db"
  server_id = azurerm_postgresql_flexible_server.main.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

# PostgreSQL Firewall Rule (allow Azure services)
resource "azurerm_postgresql_flexible_server_firewall_rule" "azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_postgresql_flexible_server.main.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

# Data source for existing ACR (for non-dev environments)
data "azurerm_container_registry" "existing" {
  count               = var.environment != "dev" ? 1 : 0
  name                = "${var.base_name}cr"
  resource_group_name = "rg-${var.base_name}-dev"
}

locals {
  acr_login_server = var.environment == "dev" ? azurerm_container_registry.main[0].login_server : data.azurerm_container_registry.existing[0].login_server
  acr_admin_username = var.environment == "dev" ? azurerm_container_registry.main[0].admin_username : data.azurerm_container_registry.existing[0].admin_username
  acr_admin_password = var.environment == "dev" ? azurerm_container_registry.main[0].admin_password : data.azurerm_container_registry.existing[0].admin_password
  acr_name = var.environment == "dev" ? azurerm_container_registry.main[0].name : data.azurerm_container_registry.existing[0].name
}

# Build and push container images to ACR
# This ensures images exist before Container Apps are created
resource "null_resource" "build_backend_image" {
  count = var.skip_image_build ? 0 : 1

  triggers = {
    # Rebuild when source files change (using a hash of key files)
    dockerfile_hash = filemd5("${var.backend_source_path}/Dockerfile")
    requirements_hash = filemd5("${var.backend_source_path}/requirements.txt")
    image_tag = var.image_tag
    acr_name = local.acr_name
  }

  provisioner "local-exec" {
    command = <<-EOT
      echo "Building and pushing backend image to ACR..."
      az acr build \
        --registry ${local.acr_name} \
        --image boilerplate-backend:${var.image_tag} \
        --file ${var.backend_source_path}/Dockerfile \
        ${var.backend_source_path}
    EOT
  }

  depends_on = [
    azurerm_container_registry.main,
    data.azurerm_container_registry.existing
  ]
}

resource "null_resource" "build_frontend_image" {
  count = var.skip_image_build ? 0 : 1

  triggers = {
    # Rebuild when source files change (using a hash of key files)
    dockerfile_hash = filemd5("${var.frontend_source_path}/Dockerfile")
    package_hash = filemd5("${var.frontend_source_path}/package.json")
    image_tag = var.image_tag
    acr_name = local.acr_name
    # Include backend URL so frontend is rebuilt when backend environment changes
    backend_url = "https://ca-${local.resource_prefix}-backend.${azurerm_container_app_environment.main.default_domain}"
  }

  provisioner "local-exec" {
    command = <<-EOT
      echo "Building and pushing frontend image to ACR..."
      az acr build \
        --registry ${local.acr_name} \
        --image boilerplate-frontend:${var.image_tag} \
        --build-arg NEXT_PUBLIC_API_URL=https://ca-${local.resource_prefix}-backend.${azurerm_container_app_environment.main.default_domain} \
        --file ${var.frontend_source_path}/Dockerfile \
        ${var.frontend_source_path}
    EOT
  }

  depends_on = [
    azurerm_container_registry.main,
    data.azurerm_container_registry.existing,
    azurerm_container_app_environment.main
  ]
}

# Backend Container App
resource "azurerm_container_app" "backend" {
  name                         = "ca-${local.resource_prefix}-backend"
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = azurerm_resource_group.main.name
  revision_mode                = "Multiple"
  tags                         = local.common_tags

  # Wait for images to be built and pushed before creating the Container App
  depends_on = [null_resource.build_backend_image]

  secret {
    name  = "acr-password"
    value = local.acr_admin_password
  }

  secret {
    name  = "db-connection"
    value = "postgresql+asyncpg://pgadmin:${local.postgres_password}@${azurerm_postgresql_flexible_server.main.fqdn}:5432/knowledge_db?ssl=require"
  }

  secret {
    name  = "jwt-secret"
    value = local.secret_key
  }

  registry {
    server               = local.acr_login_server
    username             = local.acr_admin_username
    password_secret_name = "acr-password"
  }

  ingress {
    external_enabled = true
    target_port      = 8000
    transport        = "http"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  template {
    min_replicas = local.min_replicas
    max_replicas = local.max_replicas

    container {
      name   = "backend"
      image  = "${local.acr_login_server}/boilerplate-backend:${var.image_tag}"
      cpu    = local.backend_cpu
      memory = local.backend_memory

      env {
        name  = "ENVIRONMENT"
        value = var.environment
      }

      env {
        name        = "DATABASE_URL"
        secret_name = "db-connection"
      }

      env {
        name        = "SECRET_KEY"
        secret_name = "jwt-secret"
      }

      env {
        name  = "ALLOWED_ORIGINS"
        value = "https://ca-${local.resource_prefix}-frontend.${azurerm_container_app_environment.main.default_domain}"
      }

      env {
        name  = "LOG_LEVEL"
        value = local.is_prod ? "INFO" : "DEBUG"
      }

      env {
        name  = "LOG_FORMAT"
        value = "json"
      }

      env {
        name  = "RATE_LIMIT_PER_MINUTE"
        value = local.is_prod ? "100" : "60"
      }

      liveness_probe {
        path             = "/health"
        port             = 8000
        transport        = "HTTP"
        interval_seconds = 30
      }

      readiness_probe {
        path             = "/health"
        port             = 8000
        transport        = "HTTP"
        interval_seconds = 10
      }
    }

    http_scale_rule {
      name                = "http-scaling"
      concurrent_requests = "50"
    }
  }
}

# Frontend Container App
resource "azurerm_container_app" "frontend" {
  name                         = "ca-${local.resource_prefix}-frontend"
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = azurerm_resource_group.main.name
  revision_mode                = "Multiple"
  tags                         = local.common_tags

  # Wait for images to be built and backend to be ready
  depends_on = [azurerm_container_app.backend, null_resource.build_frontend_image]

  secret {
    name  = "acr-password"
    value = local.acr_admin_password
  }

  registry {
    server               = local.acr_login_server
    username             = local.acr_admin_username
    password_secret_name = "acr-password"
  }

  ingress {
    external_enabled = true
    target_port      = 3000
    transport        = "http"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  template {
    min_replicas = local.min_replicas
    max_replicas = local.max_replicas

    container {
      name   = "frontend"
      image  = "${local.acr_login_server}/boilerplate-frontend:${var.image_tag}"
      cpu    = local.frontend_cpu
      memory = local.frontend_memory

      env {
        name  = "NEXT_PUBLIC_API_URL"
        value = "https://${azurerm_container_app.backend.ingress[0].fqdn}"
      }
    }

    http_scale_rule {
      name                = "http-scaling"
      concurrent_requests = "100"
    }
  }
}

# Outputs
output "resource_group_name" {
  description = "Resource group name"
  value       = azurerm_resource_group.main.name
}

output "container_registry_name" {
  description = "Container registry name"
  value       = var.environment == "dev" ? azurerm_container_registry.main[0].name : "${var.base_name}cr"
}

output "container_registry_login_server" {
  description = "Container registry login server"
  value       = local.acr_login_server
}

output "backend_url" {
  description = "Backend application URL"
  value       = "https://${azurerm_container_app.backend.ingress[0].fqdn}"
}

output "frontend_url" {
  description = "Frontend application URL"
  value       = "https://${azurerm_container_app.frontend.ingress[0].fqdn}"
}

output "postgres_server" {
  description = "PostgreSQL server FQDN"
  value       = azurerm_postgresql_flexible_server.main.fqdn
}

output "postgres_password" {
  description = "PostgreSQL admin password"
  value       = local.postgres_password
  sensitive   = true
}

output "jwt_secret_key" {
  description = "JWT secret key"
  value       = local.secret_key
  sensitive   = true
}
