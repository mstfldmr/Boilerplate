#!/bin/bash
# Database Migration Script for Azure PostgreSQL
# Usage: ./migrate.sh [environment] [action]
# Actions: upgrade (default), downgrade, current, history

set -e

ENVIRONMENT=${1:-dev}
ACTION=${2:-upgrade}
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
BACKEND_DIR="$PROJECT_ROOT/backend"

echo "========================================"
echo "Database Migration Tool"
echo "Environment: $ENVIRONMENT"
echo "Action: $ACTION"
echo "========================================"

# Check prerequisites
echo "Checking prerequisites..."

if ! command -v az &>/dev/null; then
    echo "Error: Azure CLI is not installed"
    echo "Install from: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
    exit 1
fi
echo "✓ Azure CLI installed"

if ! az account show &>/dev/null; then
    echo "Error: Not logged in to Azure"
    echo "Please login first: az login"
    exit 1
fi
echo "✓ Azure CLI authenticated"

# Check for Python virtual environment
if [ ! -d "$BACKEND_DIR/.venv" ]; then
    echo "Creating Python virtual environment..."
    python3 -m venv "$BACKEND_DIR/.venv"
    source "$BACKEND_DIR/.venv/bin/activate"
    pip install -q -r "$BACKEND_DIR/requirements.txt"
else
    source "$BACKEND_DIR/.venv/bin/activate"
fi
echo "✓ Python virtual environment ready"

# Get Terraform outputs
cd "$SCRIPT_DIR"

if [ ! -f "terraform.tfstate" ]; then
    echo "Error: terraform.tfstate not found"
    echo "Please run 'terraform apply' first to deploy the infrastructure"
    exit 1
fi

echo ""
echo "Retrieving database connection details from Terraform..."

POSTGRES_SERVER=$(terraform output -raw postgres_server 2>/dev/null)
POSTGRES_PASSWORD=$(terraform output -raw postgres_password 2>/dev/null)

if [ -z "$POSTGRES_SERVER" ] || [ -z "$POSTGRES_PASSWORD" ]; then
    echo "Error: Could not retrieve database credentials from Terraform state"
    exit 1
fi

DATABASE_URL="postgresql+asyncpg://pgadmin:${POSTGRES_PASSWORD}@${POSTGRES_SERVER}:5432/knowledge_db"
echo "✓ Database connection details retrieved"

# Get current public IP and add firewall rule
echo ""
echo "Configuring firewall access..."
CURRENT_IP=$(curl -s https://api.ipify.org)
RESOURCE_GROUP="rg-boilerplate-${ENVIRONMENT}"
SERVER_NAME="psql-boilerplate-${ENVIRONMENT}"

# Check if firewall rule exists
EXISTING_RULE=$(az postgres flexible-server firewall-rule show \
    --resource-group "$RESOURCE_GROUP" \
    --name "$SERVER_NAME" \
    --rule-name "MigrationAccess" 2>/dev/null || echo "")

if [ -z "$EXISTING_RULE" ]; then
    echo "Adding firewall rule for IP: $CURRENT_IP"
    az postgres flexible-server firewall-rule create \
        --resource-group "$RESOURCE_GROUP" \
        --name "$SERVER_NAME" \
        --rule-name "MigrationAccess" \
        --start-ip-address "$CURRENT_IP" \
        --end-ip-address "$CURRENT_IP" \
        --output none 2>/dev/null
else
    # Update existing rule with current IP
    az postgres flexible-server firewall-rule update \
        --resource-group "$RESOURCE_GROUP" \
        --name "$SERVER_NAME" \
        --rule-name "MigrationAccess" \
        --start-ip-address "$CURRENT_IP" \
        --end-ip-address "$CURRENT_IP" \
        --output none 2>/dev/null
fi
echo "✓ Firewall configured for IP: $CURRENT_IP"

# Run migrations
cd "$BACKEND_DIR"
export PYTHONPATH="$BACKEND_DIR"
export DATABASE_URL="$DATABASE_URL"

echo ""
echo "Running Alembic migration..."
echo "----------------------------------------"

case $ACTION in
    upgrade)
        alembic upgrade head
        ;;
    downgrade)
        REVISION=${3:-"-1"}
        alembic downgrade "$REVISION"
        ;;
    current)
        alembic current
        ;;
    history)
        alembic history --verbose
        ;;
    revision)
        MESSAGE=${3:-"auto migration"}
        alembic revision --autogenerate -m "$MESSAGE"
        ;;
    *)
        echo "Unknown action: $ACTION"
        echo ""
        echo "Usage: ./migrate.sh [environment] [action] [options]"
        echo ""
        echo "Arguments:"
        echo "  environment    Environment name: dev, staging, prod (default: dev)"
        echo "  action         Migration action (default: upgrade)"
        echo ""
        echo "Actions:"
        echo "  upgrade        Apply all pending migrations (default)"
        echo "  downgrade      Revert migrations (optional: revision, default: -1)"
        echo "  current        Show current migration revision"
        echo "  history        Show migration history"
        echo "  revision       Create new migration (optional: message)"
        echo ""
        echo "Examples:"
        echo "  ./migrate.sh dev upgrade           # Apply all migrations to dev"
        echo "  ./migrate.sh dev downgrade -1      # Revert last migration"
        echo "  ./migrate.sh dev current           # Show current revision"
        echo "  ./migrate.sh dev history           # Show migration history"
        echo "  ./migrate.sh dev revision 'add users table'  # Create new migration"
        exit 1
        ;;
esac

echo "----------------------------------------"
echo ""
echo "✓ Migration completed successfully!"
