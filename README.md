# Boilerplate

A production-ready, full-stack application boilerplate built with Next.js and FastAPI, following security and coding best practices. Use this as a starting point for your next project.

## Features

- **API Versioning** - RESTful API with `/api/v1/` prefix pattern
- **JWT Authentication** - Secure user authentication with access/refresh tokens
- **Database Integration** - PostgreSQL with async SQLAlchemy and Alembic migrations
- **Input Sanitization** - XSS prevention with HTML sanitization
- **Rate Limiting** - API protection against abuse
- **Structured Logging** - Request ID tracking for debugging
- **Comprehensive Testing** - pytest (backend), Vitest + Playwright (frontend)
- **CI/CD Pipeline** - Azure DevOps for automated testing and deployment
- **Infrastructure as Code** - Terraform for Azure Container Apps
- **Pre-commit Hooks** - Code quality enforcement with Husky and lint-staged
- **Docker Ready** - Multi-stage builds with security best practices

## Architecture

```
┌───────────────────────────────────────────────────────────-──────┐
│                    Azure Container Apps                          │
│  ┌─────────────────────┐  ┌─────────────────────┐  ┌────-─────┐  │
│  │  Frontend (Next.js) │  │  Backend (FastAPI)  │  │ Postgres │  │
│  │     Port 3000       │──│     Port 8000       │──│   5432   │  │
│  └─────────────────────┘  └─────────────────────┘  └─────-────┘  │
└───────────────────────────────────────────────────────────────-──┘
```

- **Frontend**: Next.js 16, TypeScript, Tailwind CSS, React 19
- **Backend**: FastAPI, Python 3.11, SQLAlchemy, Pydantic
- **Database**: PostgreSQL 16 with async support
- **Cloud**: Azure Container Apps, Azure Container Registry
- **CI/CD**: Azure DevOps Pipelines

## Quick Start

### Prerequisites

- Docker 20.10+ and Docker Compose 2.0+
- Node.js 20+ (for local development)
- Python 3.11+ (for local development)

### Using Docker (Recommended)

```bash
# Clone and navigate to the project
git clone <repository-url>
cd Boilerplate

# Start all services
docker-compose up --build

# Access the application
# Frontend: http://localhost:3000
# Backend API: http://localhost:8000
# API Docs: http://localhost:8000/api/docs
```

### Local Development

```bash
# Install root dependencies (Husky)
npm install

# Frontend
cd frontend
npm install
npm run dev

# Backend (in another terminal)
cd backend
python -m venv venv
source venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

## Project Structure

```
Boilerplate/
├── .github/
│   ├── dependabot.yml      # Automated dependency updates
│   ├── CODEOWNERS          # Code ownership rules
│   └── pull_request_template.md
├── .husky/                 # Git hooks
│   ├── pre-commit          # Lint before commit
│   └── pre-push            # Test before push
├── infra/                  # Azure infrastructure
│   ├── main.tf             # Terraform configuration
│   ├── deploy.sh           # Deployment script
│   └── variables.tfvars.example
├── docs/
│   └── AZURE_DEPLOYMENT.md # Azure deployment guide
├── frontend/
│   ├── src/
│   │   ├── app/            # Next.js App Router
│   │   │   ├── login/      # Login/Register page
│   │   │   └── page.tsx    # Home page
│   │   ├── components/     # React components
│   │   ├── hooks/          # Custom hooks
│   │   ├── lib/
│   │   │   ├── api/        # API client with auth
│   │   │   └── auth/       # Authentication context
│   │   └── __tests__/      # Unit tests
│   ├── e2e/                # Playwright E2E tests
│   ├── vitest.config.ts    # Vitest configuration
│   └── playwright.config.ts
├── backend/
│   ├── app/
│   │   ├── api/v1/         # API v1 routes
│   │   ├── core/           # Config, logging, security
│   │   ├── db/             # Database configuration
│   │   ├── middleware/     # Request ID, logging
│   │   ├── models/         # SQLAlchemy models
│   │   ├── schemas/        # Pydantic schemas
│   │   └── main.py         # Application entry
│   ├── alembic/            # Database migrations
│   ├── tests/              # pytest tests
│   └── pyproject.toml      # Python tooling config
├── azure-pipelines.yml     # CI pipeline
├── azure-pipelines-cd.yml  # CD pipeline
├── docker-compose.yml
└── package.json            # Root package (Husky)
```

## API Endpoints

### Authentication (`/api/v1/auth`)

| Method | Endpoint    | Description              |
|--------|-------------|--------------------------|
| POST   | `/register` | Register new user        |
| POST   | `/login`    | Login and get tokens     |
| POST   | `/refresh`  | Refresh access token     |
| GET    | `/me`       | Get current user info    |

### Users (`/api/v1/users`)

| Method | Endpoint    | Description              |
|--------|-------------|--------------------------|
| GET    | `/`         | List users (admin only)  |
| GET    | `/{id}`     | Get user by ID           |
| PUT    | `/{id}`     | Update user              |
| DELETE | `/{id}`     | Delete user              |

### Knowledge (`/api/v1/knowledge`)

| Method | Endpoint    | Description              |
|--------|-------------|--------------------------|
| GET    | `/`         | List knowledge entries   |
| POST   | `/`         | Create entry             |
| GET    | `/{id}`     | Get entry by ID          |
| PUT    | `/{id}`     | Update entry             |
| DELETE | `/{id}`     | Delete entry             |
| GET    | `/search`   | Search entries           |

### System

| Method | Endpoint      | Description              |
|--------|---------------|--------------------------|
| GET    | `/`           | API information          |
| GET    | `/health`     | Health check             |
| GET    | `/api/status` | API status (rate limited)|
| GET    | `/api/docs`   | Swagger documentation    |

## Testing

### Backend Tests

```bash
cd backend

# Run all tests
pytest

# Run with coverage
pytest --cov=app --cov-report=html

# Run specific test file
pytest tests/test_auth.py

# Run tests by marker
pytest -m unit
pytest -m integration
```

### Frontend Tests

```bash
cd frontend

# Unit tests (Vitest)
npm run test           # Watch mode
npm run test:run       # Single run
npm run test:coverage  # With coverage

# E2E tests (Playwright)
npm run test:e2e       # Headless
npm run test:e2e:ui    # Interactive UI
```

## Database

### Initialize Database

After starting the services with Docker Compose, run migrations to create the database tables:

```bash
# Start services
docker-compose up -d

# Initialize the database (run migrations)
docker-compose exec backend alembic upgrade head
```

### Migrations

```bash
# With Docker
docker-compose exec backend alembic revision --autogenerate -m "description"
docker-compose exec backend alembic upgrade head
docker-compose exec backend alembic downgrade -1
docker-compose exec backend alembic history

# Local development
cd backend
alembic revision --autogenerate -m "description"
alembic upgrade head
alembic downgrade -1
alembic history
```

## Environment Variables

### Backend (`.env`)

```env
# Application
APP_NAME="Boilerplate API"
ENVIRONMENT=development
DEBUG=false

# Security
SECRET_KEY=change-me-in-production
ALLOWED_ORIGINS=http://localhost:3000
ACCESS_TOKEN_EXPIRE_MINUTES=30
REFRESH_TOKEN_EXPIRE_DAYS=7

# Database (add ?ssl=require for Azure PostgreSQL)
DATABASE_URL=postgresql+asyncpg://postgres:postgres@localhost:5432/knowledge_db

# Rate Limiting
RATE_LIMIT_PER_MINUTE=60

# Logging
LOG_LEVEL=INFO
LOG_FORMAT=json
```

### Frontend (`.env.local`)

```env
NEXT_PUBLIC_API_URL=http://localhost:8000
NEXT_PUBLIC_API_TIMEOUT=30000
```

## Security Features

| Feature | Implementation |
|---------|---------------|
| Authentication | JWT with access/refresh tokens |
| Password Hashing | bcrypt via passlib |
| Input Sanitization | bleach library for XSS prevention |
| Rate Limiting | slowapi middleware |
| CORS | Configurable allowed origins |
| Security Headers | HSTS, X-Frame-Options, CSP |
| Request Tracking | X-Request-ID header |
| Non-root Containers | Security-hardened Docker images |

## CI/CD Pipeline (Azure DevOps)

The Azure DevOps pipelines include:

### CI Pipeline (`azure-pipelines.yml`)
1. **Backend Lint** - Ruff linter and formatter
2. **Backend Tests** - pytest with coverage
3. **Backend Security** - Bandit security scan
4. **Frontend Lint** - ESLint + TypeScript check
5. **Frontend Tests** - Vitest with coverage
6. **Frontend Build** - Next.js production build
7. **Docker Build** - Build and push to ACR
8. **E2E Tests** - Playwright multi-browser (main branch)

### CD Pipeline (`azure-pipelines-cd.yml`)
1. **Deploy to Dev** - Automatic on main branch
2. **Deploy to Staging** - After dev success + smoke tests
3. **Deploy to Production** - Manual approval required

## Azure Deployment

### Infrastructure Setup (Terraform)

```bash
cd infra

# Deploy development environment
./deploy.sh dev apply

# Deploy staging
./deploy.sh staging apply

# Deploy production
./deploy.sh prod apply
```

### Manual Deployment

```bash
# Login to ACR
az acr login --name boilerplatecr

# Build and push images (using ACR build for remote building)
az acr build --registry boilerplatecr --image boilerplate-backend:latest --file backend/Dockerfile backend/

az acr build --registry boilerplatecr --image boilerplate-frontend:latest \
    --build-arg NEXT_PUBLIC_API_URL=https://ca-boilerplate-dev-backend.<your-domain>.azurecontainerapps.io \
    --file frontend/Dockerfile frontend/

# Update container apps (dev environment example)
az containerapp update --name ca-boilerplate-dev-backend --resource-group rg-boilerplate-dev \
    --image boilerplatecr.azurecr.io/boilerplate-backend:latest

az containerapp update --name ca-boilerplate-dev-frontend --resource-group rg-boilerplate-dev \
    --image boilerplatecr.azurecr.io/boilerplate-frontend:latest
```

For detailed Azure deployment instructions, see [docs/AZURE_DEPLOYMENT.md](docs/AZURE_DEPLOYMENT.md).

## Development Commands

```bash
# Root level
npm run lint          # Lint all
npm run format        # Format all
npm run test          # Test all

# Backend
cd backend
ruff check .          # Lint Python
ruff format .         # Format Python
pytest                # Run tests

# Frontend
cd frontend
npm run lint          # ESLint
npm run type-check    # TypeScript check
npm run test          # Vitest
npm run test:e2e      # Playwright
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Make your changes
4. Run tests (`npm run test`)
5. Commit using conventional commits (`git commit -m 'feat: add amazing feature'`)
6. Push to your branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

See [CONTRIBUTING.md](CONTRIBUTING.md) for detailed guidelines.

## License

MIT License - see [LICENSE](LICENSE) for details.
