.PHONY: help build up down logs clean restart shell test

help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Available targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-15s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

build: ## Build all Docker images
	docker-compose build

build-frontend: ## Build frontend Docker image
	docker-compose build frontend

build-backend: ## Build backend Docker image
	docker-compose build backend

up: ## Start all services
	docker-compose up

up-detached: ## Start all services in background
	docker-compose up -d

down: ## Stop and remove all containers
	docker-compose down

down-volumes: ## Stop containers and remove volumes
	docker-compose down -v

logs: ## Show logs for all services
	docker-compose logs -f

logs-frontend: ## Show frontend logs
	docker-compose logs -f frontend

logs-backend: ## Show backend logs
	docker-compose logs -f backend

restart: ## Restart all services
	docker-compose restart

restart-frontend: ## Restart frontend
	docker-compose restart frontend

restart-backend: ## Restart backend
	docker-compose restart backend

clean: ## Remove containers, volumes, and images
	docker-compose down -v --rmi all

ps: ## Show running containers
	docker-compose ps

shell-frontend: ## Open shell in frontend container
	docker-compose exec frontend sh

shell-backend: ## Open shell in backend container
	docker-compose exec backend bash

test-backend: ## Run backend tests
	docker-compose exec backend pytest

dev: ## Start development environment
	@echo "Starting backend..."
	cd backend && source venv/bin/activate && uvicorn app.main:app --reload &
	@echo "Starting frontend..."
	cd frontend && npm run dev

docker-dev: ## Build and start in development mode
	docker-compose up --build

prod: ## Build and start in production mode
	docker-compose -f docker-compose.yml up --build -d

health: ## Check health of all services
	@echo "Checking backend health..."
	@curl -s http://localhost:8000/health | python3 -m json.tool || echo "Backend not responding"
	@echo "\nChecking frontend..."
	@curl -s http://localhost:3000 > /dev/null && echo "Frontend is up" || echo "Frontend not responding"

images: ## List Docker images
	docker images | grep boilerplate

prune: ## Clean up Docker system
	docker system prune -f

install-frontend: ## Install frontend dependencies
	cd frontend && npm install

install-backend: ## Install backend dependencies
	cd backend && python3 -m venv venv && source venv/bin/activate && pip install -r requirements.txt

rebuild: ## Rebuild all images without cache
	docker-compose build --no-cache

rebuild-frontend: ## Rebuild frontend without cache
	docker-compose build --no-cache frontend

rebuild-backend: ## Rebuild backend without cache
	docker-compose build --no-cache backend
