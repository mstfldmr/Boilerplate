#!/bin/bash
# Azure Infrastructure Deployment Script using Terraform
# Usage: ./deploy.sh <environment> [action]
# Actions: plan, apply, destroy (default: apply)

set -e

ENVIRONMENT=${1:-dev}
ACTION=${2:-apply}
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "========================================"
echo "Boilerplate - Terraform Deployment"
echo "Environment: $ENVIRONMENT"
echo "Action: $ACTION"
echo "========================================"

# Check prerequisites
if ! command -v terraform &>/dev/null; then
    echo "Error: Terraform is not installed"
    echo "Install from: https://developer.hashicorp.com/terraform/downloads"
    exit 1
fi

if ! az account show &>/dev/null; then
    echo "Please login to Azure first: az login"
    exit 1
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
echo "Initializing Terraform..."
terraform init -upgrade

# Run Terraform command
case $ACTION in
    plan)
        echo "Running Terraform plan..."
        terraform plan -var-file="$TFVARS_FILE" -out="${ENVIRONMENT}.tfplan"
        ;;
    apply)
        echo "Running Terraform apply..."
        terraform plan -var-file="$TFVARS_FILE" -out="${ENVIRONMENT}.tfplan"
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
        echo "1. Login to ACR:"
        echo "   az acr login --name \$(terraform output -raw container_registry_name)"
        echo ""
        echo "2. Build and push images (from project root):"
        ACR=$(terraform output -raw container_registry_login_server)
        echo "   docker build -t ${ACR}/amds-backend:latest ./backend"
        echo "   docker push ${ACR}/amds-backend:latest"
        echo "   docker build -t ${ACR}/amds-frontend:latest ./frontend"
        echo "   docker push ${ACR}/amds-frontend:latest"
        echo ""
        echo "3. Run database migrations"
        ;;
    destroy)
        echo "Running Terraform destroy..."
        terraform destroy -var-file="$TFVARS_FILE"
        ;;
    output)
        terraform output
        ;;
    *)
        echo "Unknown action: $ACTION"
        echo "Valid actions: plan, apply, destroy, output"
        exit 1
        ;;
esac
