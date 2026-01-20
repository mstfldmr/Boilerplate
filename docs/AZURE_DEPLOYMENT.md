# Azure Deployment Guide

This guide covers deploying the Boilerplate application to Azure Container Apps using Azure DevOps for CI/CD.

## Architecture Overview

```
┌────────────────────────────────────────────────────────────────────────┐
│                           Azure Cloud                                  │
│                                                                        │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │                    Resource Group                                │  │
│  │                                                                  │  │
│  │  ┌─────────────┐  ┌─────────────────────────────────────────┐    │  │
│  │  │   Azure     │  │     Container Apps Environment          │    │  │
│  │  │  Container  │  │  ┌───────────┐     ┌───────────┐        │    │  │
│  │  │  Registry   │──│  │  Backend  │     │ Frontend  │        │    │  │
│  │  │   (ACR)     │  │  │    App    │     │    App    │        │    │  │
│  │  └─────────────┘  │  └─────┬─────┘     └───────────┘        │    │  │
│  │                   └────────┼────────────────────────────────┘    │  │
│  │                            │                                     │  │
│  │                   ┌────────▼────────┐                            │  │
│  │                   │   PostgreSQL    │                            │  │
│  │                   │ Flexible Server │                            │  │
│  │                   └─────────────────┘                            │  │
│  └──────────────────────────────────────────────────────────────────┘  │
│                                                                        │
│  ┌──────────────────┐                                                  │
│  │  Log Analytics   │                                                  │
│  │    Workspace     │                                                  │
│  └──────────────────┘                                                  │
└────────────────────────────────────────────────────────────────────────┘
```

## Prerequisites

- Azure subscription
- Azure DevOps organization
- Terraform >= 1.5.0
- Azure CLI

## Infrastructure Setup

### 1. Initial Azure Configuration

```bash
# Login to Azure
az login

# Set your subscription
az account set --subscription "Your Subscription Name"

# Create a service principal for Terraform
az ad sp create-for-rbac \
    --name "sp-boilerplate-terraform" \
    --role Contributor \
    --scopes /subscriptions/<subscription-id> \
    --sdk-auth
```

### 2. Deploy Infrastructure with Terraform

```bash
cd infra

# Deploy development environment
./deploy.sh dev apply

# Deploy staging environment
./deploy.sh staging apply

# Deploy production environment
./deploy.sh prod apply
```

### 3. Terraform Outputs

After deployment, retrieve important values:

```bash
# Get all outputs
terraform output

# Get specific outputs
terraform output backend_url
terraform output frontend_url
terraform output container_registry_login_server

# Get sensitive outputs
terraform output -raw postgres_password
terraform output -raw jwt_secret_key
```

## Azure DevOps Setup

### 1. Create Variable Groups

Create the following variable groups in Azure DevOps:

#### `boilerplate-vars` (shared)
| Variable | Value |
|----------|-------|
| dockerRegistryServiceConnection | Your ACR service connection |
| backendImageRepository | boilerplate-backend |
| frontendImageRepository | boilerplate-frontend |
| NEXT_PUBLIC_API_URL | Backend URL |

#### `boilerplate-dev-vars`
| Variable | Value | Secret |
|----------|-------|--------|
| DATABASE_URL | `postgresql+asyncpg://user:pass@host:5432/db?ssl=require` | Yes |
| SECRET_KEY | JWT secret key | Yes |
| ALLOWED_ORIGINS | Frontend URL | No |
| AZURE_CONTAINER_APPS_DOMAIN | e.g., `whitepebble-73ad5471.westus2.azurecontainerapps.io` | No |

#### `boilerplate-staging-vars` and `boilerplate-prod-vars`
Same structure as dev, with environment-specific values.

**Important:** The `DATABASE_URL` must include `?ssl=require` for Azure PostgreSQL connections.

### 2. Create Service Connections

1. **Azure Resource Manager**: For deploying to Azure
   - Name: `Azure-Service-Connection`
   - Scope: Subscription or specific resource groups

2. **Docker Registry**: For pushing images to ACR
   - Name: `boilerplate-acr-connection`
   - Registry: Your ACR login server

### 3. Create Pipelines

1. Go to Pipelines > New Pipeline
2. Select your repository
3. Choose "Existing Azure Pipelines YAML file"
4. Select `azure-pipelines.yml` for CI
5. Repeat for `azure-pipelines-cd.yml` for CD

### 4. Configure Environments

Create environments with approval gates:

1. **development**: No approval required
2. **staging**: Optional approval
3. **production**: Required approval from designated approvers

## CI/CD Pipeline Flow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        CI Pipeline (azure-pipelines.yml)                │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                         │
│  ┌─────────────┐   ┌─────────────┐   ┌─────────────┐                    │
│  │   Backend   │   │   Backend   │   │   Backend   │                    │
│  │    Lint     │   │    Test     │   │  Security   │                    │
│  └─────────────┘   └─────────────┘   └─────────────┘                    │
│                                                                         │
│  ┌─────────────┐   ┌─────────────┐   ┌─────────────┐                    │
│  │  Frontend   │   │  Frontend   │   │  Frontend   │                    │
│  │    Lint     │   │    Test     │   │   Build     │                    │
│  └─────────────┘   └─────────────┘   └─────────────┘                    │
│                            │                                            │
│                            ▼                                            │
│                   ┌─────────────────┐                                   │
│                   │  Docker Build   │                                   │
│                   │   & Push ACR    │                                   │
│                   └────────┬────────┘                                   │
│                            │                                            │
│                            ▼                                            │
│                   ┌─────────────────┐                                   │
│                   │   E2E Tests     │                                   │
│                   │  (main branch)  │                                   │
│                   └─────────────────┘                                   │
└─────────────────────────────────────────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                      CD Pipeline (azure-pipelines-cd.yml)               │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                         │
│  ┌─────────────┐         ┌─────────────┐         ┌─────────────┐        │
│  │   Deploy    │  ──▶    │   Deploy    │  ──▶    │   Deploy    │        │
│  │     Dev     │         │   Staging   │         │    Prod     │        │
│  └─────────────┘         └──────┬──────┘         └─────────────┘        │
│                                 │                        ▲              │
│                                 ▼                        │              │
│                          ┌─────────────┐          ┌─────────────┐       │
│                          │   Smoke     │          │  Approval   │       │
│                          │   Tests     │  ──▶     │   Gate      │       │
│                          └─────────────┘          └─────────────┘       │
└─────────────────────────────────────────────────────────────────────────┘
```

## Manual Deployment

### Build and Push Images

```bash
# Option 1: Build remotely using ACR (recommended)
az acr build --registry boilerplatecr --image boilerplate-backend:v1.0.0 \
    --file backend/Dockerfile backend/

az acr build --registry boilerplatecr --image boilerplate-frontend:v1.0.0 \
    --build-arg NEXT_PUBLIC_API_URL=https://ca-boilerplate-dev-backend.<your-domain>.azurecontainerapps.io \
    --file frontend/Dockerfile frontend/

# Option 2: Build locally and push
az acr login --name boilerplatecr
docker build -t boilerplatecr.azurecr.io/boilerplate-backend:v1.0.0 ./backend
docker push boilerplatecr.azurecr.io/boilerplate-backend:v1.0.0
```

### Update Container Apps

```bash
# Update backend (dev environment)
az containerapp update \
    --name ca-boilerplate-dev-backend \
    --resource-group rg-boilerplate-dev \
    --image boilerplatecr.azurecr.io/boilerplate-backend:v1.0.0

# Update frontend (dev environment)
az containerapp update \
    --name ca-boilerplate-dev-frontend \
    --resource-group rg-boilerplate-dev \
    --image boilerplatecr.azurecr.io/boilerplate-frontend:v1.0.0
```

### Resource Naming Convention

Resources follow the pattern: `{type}-{base}-{env}-{component}`

| Environment | Backend App | Frontend App | Resource Group |
|-------------|-------------|--------------|----------------|
| dev | ca-boilerplate-dev-backend | ca-boilerplate-dev-frontend | rg-boilerplate-dev |
| staging | ca-boilerplate-staging-backend | ca-boilerplate-staging-frontend | rg-boilerplate-staging |
| prod | ca-boilerplate-backend | ca-boilerplate-frontend | rg-boilerplate |

### Run Database Migrations

Run migrations locally (requires temporary firewall rule):

```bash
cd backend

# Add your IP to PostgreSQL firewall temporarily
az postgres flexible-server firewall-rule create \
    --resource-group rg-boilerplate-dev \
    --name psql-boilerplate-dev \
    --rule-name TempAccess \
    --start-ip-address <your-ip> \
    --end-ip-address <your-ip>

# Run migrations (DATABASE_URL must include ?ssl=require)
source venv/bin/activate
export DATABASE_URL="postgresql+asyncpg://pgadmin:<password>@psql-boilerplate-dev.postgres.database.azure.com:5432/knowledge_db?ssl=require"
export PYTHONPATH=$(pwd)
alembic upgrade head

# Remove temporary firewall rule
az postgres flexible-server firewall-rule delete \
    --resource-group rg-boilerplate-dev \
    --name psql-boilerplate-dev \
    --rule-name TempAccess --yes
```

## Monitoring

### View Logs

```bash
# Stream backend logs (dev environment)
az containerapp logs show \
    --name ca-boilerplate-dev-backend \
    --resource-group rg-boilerplate-dev \
    --follow

# Query logs in Log Analytics
az monitor log-analytics query \
    --workspace <workspace-id> \
    --analytics-query "ContainerAppConsoleLogs_CL | where ContainerAppName_s == 'ca-boilerplate-dev-backend' | order by TimeGenerated desc | take 100"
```

### View Metrics

```bash
# Get container app metrics (dev environment)
az monitor metrics list \
    --resource /subscriptions/<sub>/resourceGroups/rg-boilerplate-dev/providers/Microsoft.App/containerApps/ca-boilerplate-dev-backend \
    --metric "Requests" "TotalRequests" "UsageNanoCores"
```

## Scaling

### Manual Scaling

```bash
# Scale backend (dev environment)
az containerapp update \
    --name ca-boilerplate-dev-backend \
    --resource-group rg-boilerplate-dev \
    --min-replicas 2 \
    --max-replicas 10
```

### Auto-scaling Rules

Auto-scaling is configured in Terraform with HTTP-based scaling:
- Backend: Scales at 50 concurrent requests
- Frontend: Scales at 100 concurrent requests

## Troubleshooting

### Container App Not Starting

```bash
# Check revision status (dev environment)
az containerapp revision list \
    --name ca-boilerplate-dev-backend \
    --resource-group rg-boilerplate-dev \
    --output table

# View system logs
az containerapp logs show \
    --name ca-boilerplate-dev-backend \
    --resource-group rg-boilerplate-dev \
    --type system
```

### Database Connection Issues

```bash
# Test PostgreSQL connectivity
az postgres flexible-server connect \
    --name psql-boilerplate-dev \
    --admin-user pgadmin \
    --admin-password <password> \
    --database-name knowledge_db

# Verify DATABASE_URL includes ?ssl=require
# Check firewall rules allow Azure services
az postgres flexible-server firewall-rule list \
    --resource-group rg-boilerplate-dev \
    --name psql-boilerplate-dev
```

### Image Pull Failures

```bash
# Verify ACR credentials
az acr credential show --name boilerplatecr

# Check container app registry configuration
az containerapp show \
    --name ca-boilerplate-dev-backend \
    --resource-group rg-boilerplate-dev \
    --query "properties.configuration.registries"
```

## Cost Optimization

| Environment | Recommended SKU | Estimated Monthly Cost |
|-------------|-----------------|------------------------|
| Development | B_Standard_B1ms (DB), 0.5 CPU (Apps) | ~$50-80 |
| Staging | B_Standard_B1ms (DB), 0.5 CPU (Apps) | ~$50-80 |
| Production | GP_Standard_D2s_v3 (DB), 1.0 CPU (Apps) | ~$200-400 |

## Security Best Practices

1. **Secrets Management**: Store secrets in Azure Key Vault (future enhancement)
2. **Network Security**: Use private endpoints for PostgreSQL
3. **RBAC**: Implement least-privilege access
4. **Monitoring**: Enable Azure Defender for Container Apps
5. **Compliance**: Enable Azure Policy for compliance checking
