#!/bin/bash
# Azure Infrastructure Deployment Script using Terraform
# Usage: ./deploy.sh <environment> [action] [options]
# Actions: plan, apply, destroy, output (default: apply)
# Options: --skip-image-build  Skip building container images

set -e

ENVIRONMENT=${1:-dev}
ACTION=${2:-apply}
SKIP_IMAGE_BUILD=false
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Parse additional options
shift 2 2>/dev/null || true
while [[ $# -gt 0 ]]; do
    case $1 in
        --skip-image-build)
            SKIP_IMAGE_BUILD=true
            shift
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

echo "========================================"
echo "Boilerplate - Terraform Deployment"
echo "Environment: $ENVIRONMENT"
echo "Action: $ACTION"
echo "Skip Image Build: $SKIP_IMAGE_BUILD"
echo "========================================"

# Check prerequisites
echo "Checking prerequisites..."

if ! command -v terraform &>/dev/null; then
    echo "Error: Terraform is not installed"
    echo "Install from: https://developer.hashicorp.com/terraform/downloads"
    exit 1
fi
echo "✓ Terraform installed"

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

# Verify source directories exist (needed for image builds)
if [ "$SKIP_IMAGE_BUILD" = false ] && [ "$ACTION" = "apply" ]; then
    if [ ! -f "$PROJECT_ROOT/backend/Dockerfile" ]; then
        echo "Error: Backend Dockerfile not found at $PROJECT_ROOT/backend/Dockerfile"
        exit 1
    fi
    if [ ! -f "$PROJECT_ROOT/frontend/Dockerfile" ]; then
        echo "Error: Frontend Dockerfile not found at $PROJECT_ROOT/frontend/Dockerfile"
        exit 1
    fi
    echo "✓ Source directories verified"
fi

cd "$SCRIPT_DIR"

# Create tfvars file for environment if it doesn't exist
TFVARS_FILE="terraform.${ENVIRONMENT}.tfvars"
if [ ! -f "$TFVARS_FILE" ]; then
    echo "Creating $TFVARS_FILE..."
    cat > "$TFVARS_FILE" << EOF
environment = "${ENVIRONMENT}"
location    = "westeurope"
base_name   = "amds"
image_tag   = "latest"
EOF
fi

# Initialize Terraform
echo ""
echo "Initializing Terraform..."
terraform init -upgrade

# Build extra vars for skip_image_build
EXTRA_VARS=""
if [ "$SKIP_IMAGE_BUILD" = true ]; then
    EXTRA_VARS="-var skip_image_build=true"
fi

# Run Terraform command
case $ACTION in
    plan)
        echo ""
        echo "Running Terraform plan..."
        terraform plan -var-file="$TFVARS_FILE" $EXTRA_VARS -out="${ENVIRONMENT}.tfplan"
        ;;
    apply)
        echo ""
        echo "Running Terraform apply..."
        if [ "$SKIP_IMAGE_BUILD" = false ]; then
            echo ""
            echo "Note: Container images will be built and pushed to ACR automatically."
            echo "This may take several minutes on first deployment."
            echo ""
        fi
        terraform plan -var-file="$TFVARS_FILE" $EXTRA_VARS -out="${ENVIRONMENT}.tfplan"
        terraform apply "${ENVIRONMENT}.tfplan"

        echo ""
        echo "========================================"
        echo "Deployment Complete!"
        echo "========================================"
        echo ""
        echo "Outputs:"
        terraform output -json | jq -r 'to_entries[] | select(.value.sensitive != true) | "\(.key): \(.value.value)"'
        echo ""
        echo "To get sensitive outputs:"
        echo "  terraform output postgres_password"
        echo "  terraform output jwt_secret_key"
        echo ""
        echo "Next steps:"
        echo "1. Run database migrations (if needed):"
        echo "   - Add your IP to PostgreSQL firewall"
        echo "   - Run: alembic upgrade head"
        echo ""
        echo "2. To redeploy with new code changes:"
        echo "   ./deploy.sh $ENVIRONMENT apply"
        echo ""
        echo "3. To skip image rebuild (if images unchanged):"
        echo "   ./deploy.sh $ENVIRONMENT apply --skip-image-build"
        ;;
    destroy)
        echo ""
        echo "Running Terraform destroy..."
        terraform destroy -var-file="$TFVARS_FILE" $EXTRA_VARS
        ;;
    output)
        terraform output
        ;;
    *)
        echo "Unknown action: $ACTION"
        echo ""
        echo "Usage: ./deploy.sh <environment> [action] [options]"
        echo ""
        echo "Arguments:"
        echo "  environment    Environment name: dev, staging, prod (default: dev)"
        echo "  action         Terraform action: plan, apply, destroy, output (default: apply)"
        echo ""
        echo "Options:"
        echo "  --skip-image-build    Skip building and pushing container images"
        echo ""
        echo "Examples:"
        echo "  ./deploy.sh dev apply              # Deploy dev with image build"
        echo "  ./deploy.sh dev apply --skip-image-build  # Deploy without rebuilding images"
        echo "  ./deploy.sh prod plan              # Preview production deployment"
        echo "  ./deploy.sh dev destroy            # Destroy dev environment"
        exit 1
        ;;
esac
