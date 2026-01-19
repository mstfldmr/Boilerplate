# Boilerplate Backend

FastAPI backend for the Boilerplate system with secure CORS configuration.

## Features

- **FastAPI** - Modern, fast web framework for building APIs
- **CORS Configuration** - Secure cross-origin resource sharing
- **Pydantic** - Data validation using Python type hints
- **Async/Await** - Asynchronous request handling
- **OpenAPI Documentation** - Auto-generated API documentation

## Getting Started

### Prerequisites

- Python 3.8+
- pip

### Installation

1. Create and activate virtual environment:
```bash
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
```

2. Install dependencies:
```bash
pip install -r requirements.txt
```

3. Configure environment variables:
```bash
cp .env.example .env
# Edit .env with your settings
```

### Running the Server

Development mode with auto-reload:
```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Or using Python:
```bash
python -m app.main
```

The API will be available at:
- **API**: http://localhost:8000
- **Interactive Docs**: http://localhost:8000/api/docs
- **ReDoc**: http://localhost:8000/api/redoc

## Project Structure

```
backend/
├── app/
│   ├── __init__.py
│   ├── main.py           # FastAPI application entry point
│   └── routers/          # API route handlers
│       ├── __init__.py
│       └── knowledge.py  # Knowledge management endpoints
├── venv/                 # Virtual environment
├── .env                  # Environment variables (not in git)
├── .env.example          # Example environment variables
├── .gitignore
├── requirements.txt      # Python dependencies
└── README.md
```

## API Endpoints

### Root Endpoints

- `GET /` - API information
- `GET /health` - Health check
- `GET /api/status` - API status

### Knowledge Management

- `GET /api/knowledge/` - List all knowledge entries
- `GET /api/knowledge/{id}` - Get specific knowledge entry
- `POST /api/knowledge/` - Create new knowledge entry
- `PUT /api/knowledge/{id}` - Update knowledge entry
- `DELETE /api/knowledge/{id}` - Delete knowledge entry
- `GET /api/knowledge/search/{query}` - Search knowledge entries

### Request Examples

**Create Knowledge Entry:**
```bash
curl -X POST "http://localhost:8000/api/knowledge/" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Sample Knowledge",
    "content": "This is sample content",
    "category": "general",
    "tags": ["sample", "test"]
  }'
```

**List All Knowledge:**
```bash
curl "http://localhost:8000/api/knowledge/"
```

**Search Knowledge:**
```bash
curl "http://localhost:8000/api/knowledge/search/sample"
```

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `ENVIRONMENT` | Environment name | `development` |
| `ALLOWED_ORIGINS` | Comma-separated CORS origins | `http://localhost:3000,http://localhost:3001` |
| `HOST` | Server host | `0.0.0.0` |
| `PORT` | Server port | `8000` |
| `SECRET_KEY` | Secret key for security | (change in production) |

## Security Features

### CORS Configuration

The API is configured to accept requests from the Next.js frontend. The allowed origins are specified in the `.env` file:

```
ALLOWED_ORIGINS=http://localhost:3000,http://localhost:3001
```

### Security Headers

The API includes:
- CORS protection with specific allowed origins
- Credential support for secure authentication
- Specific allowed methods and headers
- Error handling with proper status codes

## Development

### Adding New Endpoints

1. Create a new router in `app/routers/`
2. Define your endpoints using FastAPI route decorators
3. Import and include the router in `app/main.py`

Example:
```python
# app/routers/my_router.py
from fastapi import APIRouter

router = APIRouter(prefix="/api/myroute", tags=["myroute"])

@router.get("/")
async def my_endpoint():
    return {"message": "Hello"}
```

```python
# app/main.py
from app.routers import my_router
app.include_router(my_router.router)
```

### Testing the API

Use the interactive API documentation at http://localhost:8000/api/docs to test endpoints directly in your browser.

## Database Migrations

This project uses [Alembic](https://alembic.sqlalchemy.org/) for database migrations with async PostgreSQL support.

### Running Migrations (Azure)

Use the migration script in the `infra/` directory:

```bash
# Apply all pending migrations
./infra/migrate.sh dev upgrade

# Show current migration revision
./infra/migrate.sh dev current

# Show migration history
./infra/migrate.sh dev history

# Revert last migration
./infra/migrate.sh dev downgrade -1

# Create a new migration
./infra/migrate.sh dev revision "add new table"
```

The script automatically:
- Retrieves database credentials from Terraform state
- Adds your IP to the Azure PostgreSQL firewall
- Runs the specified Alembic command

### Running Migrations (Local/Docker)

For local development with Docker:

```bash
# Start the database
docker-compose up -d postgres

# Run migrations
cd backend
source .venv/bin/activate
export PYTHONPATH=$(pwd)
export DATABASE_URL="postgresql+asyncpg://postgres:postgres@localhost:5432/knowledge_db"
alembic upgrade head
```

### Creating New Migrations

When you modify SQLAlchemy models, create a new migration:

```bash
# Auto-generate migration from model changes
alembic revision --autogenerate -m "description of changes"

# Or create an empty migration
alembic revision -m "description of changes"
```

### Migration Files

Migration files are stored in `alembic/versions/`. Each migration has:
- `upgrade()` - Apply the migration
- `downgrade()` - Revert the migration

## Production Deployment

1. Set `ENVIRONMENT=production` in `.env`
2. Update `SECRET_KEY` with a secure random key
3. Configure `ALLOWED_ORIGINS` for your production frontend
4. Use a production ASGI server like Gunicorn:

```bash
pip install gunicorn
gunicorn app.main:app -w 4 -k uvicorn.workers.UvicornWorker
```

## Frontend Integration

This backend is designed to work with the Next.js frontend in the `frontend/` directory. Make sure:

1. Backend is running on port 8000
2. Frontend environment variables point to `http://localhost:8000`
3. CORS is configured to allow the frontend origin

## License

MIT
