# Contributing to Boilerplate

Thank you for your interest in contributing! This document provides guidelines and instructions for contributing to the project.

## Code of Conduct

By participating in this project, you agree to maintain a respectful and inclusive environment for everyone.

## Getting Started

### Prerequisites

- Node.js 20+
- Python 3.11+
- Docker and Docker Compose
- Git

### Development Setup

1. **Fork and clone the repository**

```bash
git clone https://github.com/your-username/Boilerplate.git
cd Boilerplate
```

2. **Install root dependencies (Husky hooks)**

```bash
npm install
```

3. **Set up the backend**

```bash
cd backend
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate
pip install -r requirements.txt
```

4. **Set up the frontend**

```bash
cd frontend
npm install
```

5. **Start the database**

```bash
docker-compose up postgres -d
```

6. **Run migrations**

```bash
cd backend
alembic upgrade head
```

7. **Start development servers**

```bash
# Terminal 1: Backend
cd backend && uvicorn app.main:app --reload

# Terminal 2: Frontend
cd frontend && npm run dev
```

## Development Workflow

### Branch Naming

Use descriptive branch names with prefixes:

- `feature/` - New features (e.g., `feature/user-profile`)
- `fix/` - Bug fixes (e.g., `fix/login-validation`)
- `docs/` - Documentation updates (e.g., `docs/api-guide`)
- `refactor/` - Code refactoring (e.g., `refactor/auth-module`)
- `test/` - Test additions (e.g., `test/knowledge-api`)

### Commit Messages

Follow [Conventional Commits](https://www.conventionalcommits.org/):

```
type(scope): description

[optional body]

[optional footer]
```

**Types:**
- `feat` - New feature
- `fix` - Bug fix
- `docs` - Documentation
- `style` - Code style (formatting, semicolons)
- `refactor` - Code refactoring
- `test` - Adding tests
- `chore` - Maintenance tasks

**Examples:**

```
feat(auth): add password reset functionality

fix(api): correct rate limiting calculation

docs(readme): update installation instructions

test(knowledge): add unit tests for search endpoint
```

### Code Style

#### Python (Backend)

- Follow PEP 8 style guide
- Use type hints for all functions
- Format with `ruff format`
- Lint with `ruff check`

```bash
cd backend
ruff check .
ruff format .
```

#### TypeScript (Frontend)

- Use TypeScript strict mode
- Follow ESLint rules
- Use functional components with hooks

```bash
cd frontend
npm run lint
npm run type-check
```

### Testing

#### Backend Tests

```bash
cd backend

# Run all tests
pytest

# Run with coverage
pytest --cov=app --cov-report=html

# Run specific tests
pytest tests/test_auth.py -v
```

#### Frontend Tests

```bash
cd frontend

# Unit tests
npm run test:run

# E2E tests
npm run test:e2e
```

### Pre-commit Hooks

Husky runs automatically on commit:
- Linting (ESLint, Ruff)
- Formatting check
- Type checking

If hooks fail, fix the issues before committing.

## Pull Request Process

1. **Create a feature branch**

```bash
git checkout -b feature/your-feature
```

2. **Make your changes**

- Write clean, documented code
- Add tests for new functionality
- Update documentation if needed

3. **Run all checks locally**

```bash
npm run lint
npm run test
```

4. **Push and create PR**

```bash
git push origin feature/your-feature
```

5. **Fill out the PR template**

- Describe your changes
- Link related issues
- Add screenshots if applicable

6. **Address review feedback**

- Respond to comments
- Make requested changes
- Re-request review when ready

## Project Structure

```
├── backend/
│   ├── app/
│   │   ├── api/v1/      # API endpoints
│   │   ├── core/        # Config, security, logging
│   │   ├── db/          # Database setup
│   │   ├── middleware/  # Custom middleware
│   │   ├── models/      # SQLAlchemy models
│   │   └── schemas/     # Pydantic schemas
│   └── tests/           # Backend tests
├── frontend/
│   ├── src/
│   │   ├── app/         # Next.js pages
│   │   ├── components/  # React components
│   │   ├── hooks/       # Custom hooks
│   │   └── lib/         # Utilities
│   └── e2e/             # E2E tests
└── .github/             # CI/CD workflows
```

## Adding New Features

### Backend API Endpoint

1. Create/update schema in `backend/app/schemas/`
2. Add database model if needed in `backend/app/models/`
3. Create migration: `alembic revision --autogenerate -m "description"`
4. Add endpoint in `backend/app/api/v1/`
5. Write tests in `backend/tests/`
6. Update API documentation

### Frontend Component

1. Create component in `frontend/src/components/`
2. Add types in `frontend/src/lib/api/types.ts`
3. Write tests in `frontend/src/__tests__/`
4. Add E2E test if needed in `frontend/e2e/`

## Security

- Never commit secrets or credentials
- Use environment variables for configuration
- Sanitize all user inputs
- Follow OWASP security guidelines
- Report security issues privately

## Questions?

- Open a GitHub issue for bugs or features
- Start a discussion for general questions
- Check existing issues before creating new ones

Thank you for contributing!
