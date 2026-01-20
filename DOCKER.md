# Docker Deployment Guide

Complete guide for running Boilerplate using Docker.

## Prerequisites

- Docker 20.10+ ([Install Docker](https://docs.docker.com/get-docker/))
- Docker Compose 2.0+ (included with Docker Desktop)

## Quick Start

### 1. Build and Start All Services

```bash
# From the project root directory
docker-compose up --build
```

This will:
- Build the frontend Docker image
- Build the backend Docker image
- Start both services with proper networking
- Frontend will be available at http://localhost:3000
- Backend API will be available at http://localhost:8000

### 2. Stop Services

```bash
# Stop and remove containers (data preserved)
docker-compose down

# Stop, remove containers, and remove volumes (data deleted)
docker-compose down -v
```

## Available Commands

### Build Commands

```bash
# Build all services
docker-compose build

# Build specific service
docker-compose build frontend
docker-compose build backend

# Build without cache (clean build)
docker-compose build --no-cache
```

### Run Commands

```bash
# Start in foreground (see logs)
docker-compose up

# Start in background (detached mode)
docker-compose up -d

# Start specific service
docker-compose up frontend
docker-compose up backend

# Rebuild and start
docker-compose up --build
```

### View Logs

```bash
# View all logs
docker-compose logs

# Follow logs in real-time
docker-compose logs -f

# View logs for specific service
docker-compose logs frontend
docker-compose logs backend

# Follow logs for specific service
docker-compose logs -f frontend
```

### Manage Containers

```bash
# List running containers
docker-compose ps

# Stop services
docker-compose stop

# Start stopped services
docker-compose start

# Restart services
docker-compose restart

# Restart specific service
docker-compose restart frontend
```

### Clean Up

```bash
# Remove stopped containers
docker-compose rm

# Remove containers and networks
docker-compose down

# Remove containers, networks, and volumes
docker-compose down -v

# Remove containers, networks, volumes, and images
docker-compose down -v --rmi all
```

## Service URLs

When running with Docker Compose:

| Service | URL | Description |
|---------|-----|-------------|
| Frontend | http://localhost:3000 | Next.js web application |
| Backend API | http://localhost:8000 | FastAPI backend |
| API Docs | http://localhost:8000/api/docs | Interactive API documentation |
| ReDoc | http://localhost:8000/api/redoc | Alternative API documentation |

## Environment Configuration

### Using .env File

Create a `.env` file in the project root:

```bash
# Backend
ENVIRONMENT=production
ALLOWED_ORIGINS=http://localhost:3000,https://yourdomain.com
SECRET_KEY=your-super-secret-key-change-this

# Frontend
NEXT_PUBLIC_API_URL=http://localhost:8000
NEXT_PUBLIC_API_TIMEOUT=30000
```

Then run:
```bash
docker-compose --env-file .env up
```

### Override docker-compose.yml

For development, create `docker-compose.override.yml`:

```yaml
version: '3.8'

services:
  backend:
    environment:
      - DEBUG=true
    volumes:
      - ./backend:/app

  frontend:
    environment:
      - NODE_ENV=development
```

Docker Compose will automatically merge this with `docker-compose.yml`.

## Health Checks

Both services include health checks:

### Backend Health Check
```bash
curl http://localhost:8000/health
```

Response:
```json
{
  "status": "healthy",
  "service": "Boilerplate API"
}
```

### Check Service Status
```bash
docker-compose ps
```

Services should show "Up" or "Up (healthy)" status.

## Troubleshooting

### Port Already in Use

If ports 3000 or 8000 are already in use, modify `docker-compose.yml`:

```yaml
services:
  frontend:
    ports:
      - "3001:3000"  # Map to different host port

  backend:
    ports:
      - "8001:8000"  # Map to different host port
```

Then update `NEXT_PUBLIC_API_URL` in frontend environment to match the new backend port.

### Build Fails

```bash
# Clean build without cache
docker-compose build --no-cache

# Remove old images and rebuild
docker-compose down --rmi all
docker-compose up --build
```

### Container Keeps Restarting

Check logs:
```bash
docker-compose logs -f backend
docker-compose logs -f frontend
```

Common issues:
- Port conflicts
- Missing environment variables
- Application errors (check logs)

### Permission Issues

```bash
# Fix permissions in bind mounts
sudo chown -R $(whoami):$(whoami) ./backend
sudo chown -R $(whoami):$(whoami) ./frontend
```

### Network Issues

```bash
# Recreate network
docker-compose down
docker network prune
docker-compose up
```

## Production Deployment

### 1. Update Environment Variables

Create a production `.env` file:

```bash
ENVIRONMENT=production
ALLOWED_ORIGINS=https://yourdomain.com
SECRET_KEY=$(openssl rand -base64 32)
NEXT_PUBLIC_API_URL=https://api.yourdomain.com
```

### 2. Use Production Compose File

Create `docker-compose.prod.yml`:

```yaml
version: '3.8'

services:
  backend:
    restart: always
    environment:
      - ENVIRONMENT=production

  frontend:
    restart: always
    environment:
      - NODE_ENV=production
```

Run:
```bash
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```

### 3. Use a Reverse Proxy

For production, use nginx or traefik as a reverse proxy:

Example nginx config:
```nginx
server {
    listen 80;
    server_name yourdomain.com;

    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}

server {
    listen 80;
    server_name api.yourdomain.com;

    location / {
        proxy_pass http://localhost:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

## Monitoring

### View Resource Usage

```bash
# Real-time resource usage
docker stats

# Specific service
docker stats boilerplate-frontend boilerplate-backend
```

### Inspect Containers

```bash
# Inspect container details
docker inspect boilerplate-frontend

# View container processes
docker top boilerplate-frontend
```

## Development Workflow

### Local Development with Hot Reload

For development, you may want to run services without Docker:

```bash
# Terminal 1: Backend
cd backend
source venv/bin/activate
uvicorn app.main:app --reload

# Terminal 2: Frontend
cd frontend
npm run dev
```

### Using Docker for Backend Only

```bash
# Start only backend
docker-compose up backend
```

Then run frontend locally for faster development.

## Backup and Restore

### Backup

Currently using in-memory storage. For production, you would:

1. Add a database service (PostgreSQL, MongoDB, etc.)
2. Use docker volumes for persistent storage
3. Backup volumes regularly

Example with PostgreSQL:
```bash
# Backup database
docker-compose exec backend pg_dump -U postgres dbname > backup.sql

# Backup volumes
docker run --rm -v boilerplate_data:/data -v $(pwd):/backup alpine tar czf /backup/data-backup.tar.gz /data
```

### Restore

```bash
# Restore database
docker-compose exec -T backend psql -U postgres dbname < backup.sql

# Restore volumes
docker run --rm -v boilerplate_data:/data -v $(pwd):/backup alpine tar xzf /backup/data-backup.tar.gz -C /
```

## Advanced Configuration

### Multi-Stage Builds

The Dockerfiles use multi-stage builds for optimization:
- **Frontend**: deps → builder → runner (394MB final image)
- **Backend**: Single stage with minimal Python image (491MB)

### Custom Networks

```yaml
networks:
  boilerplate-network:
    driver: bridge
    ipam:
      config:
        - subnet: 172.28.0.0/16
```

### Resource Limits

Add resource constraints:

```yaml
services:
  backend:
    deploy:
      resources:
        limits:
          cpus: '1.0'
          memory: 512M
        reservations:
          cpus: '0.5'
          memory: 256M
```

## Security Best Practices

1. **Non-root user**: Both containers run as non-root users
2. **Minimal base images**: Using alpine and slim variants
3. **No secrets in images**: Use environment variables
4. **Health checks**: Monitor service health
5. **Security headers**: Configured in Next.js
6. **CORS**: Properly configured in FastAPI

## Support

For issues:
1. Check logs: `docker-compose logs -f`
2. Verify health: `docker-compose ps`
3. Review configuration: `docker-compose config`
4. Check documentation: [README.md](README.md)
