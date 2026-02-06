# Quickstart: Containerized Application

## Prerequisites

- Docker Desktop installed and running
- Docker Compose plugin installed
- Git (to clone the repository if needed)

## Setup Instructions

### 1. Clone the Repository (if needed)
```bash
git clone <repository-url>
cd <repository-directory>
```

### 2. Navigate to Project Root
```bash
cd full-stack-todo-app-phase-4
```

### 3. Build and Start Containers
```bash
# Build and start all services in detached mode
docker-compose up --build -d

# Or start without detaching to see logs
docker-compose up --build
```

### 4. Access the Applications
- Frontend: http://localhost:3000
- Backend: http://localhost:8000/docs (Swagger UI)

## Development Mode

### With Hot Reload
The docker-compose configuration supports development with hot reloading:

```bash
# Start services with development configuration
docker-compose -f docker-compose.dev.yml up --build
```

### Access Development Features
- Code changes in the frontend directory will trigger hot reload
- Code changes in the backend directory will restart the server
- Logs are visible in the terminal

## Production Mode

### Build Production Images
```bash
# Build optimized production images
docker-compose -f docker-compose.prod.yml build

# Start production services
docker-compose -f docker-compose.prod.yml up -d
```

## Environment Configuration

### Copy Environment Files
```bash
# Copy sample environment files
cp backend/.env.example backend/.env
cp frontend/.env.example frontend/.env
```

### Update Environment Variables
Edit the `.env` files with appropriate values for your deployment.

## Database Setup

### Initial Migration
```bash
# Run database migrations
docker-compose exec backend alembic upgrade head
```

### Alternative: Run Migration from Host
```bash
cd backend
docker run --rm -v $(pwd):/app -w /app python:3.11-slim alembic upgrade head
```

## Useful Commands

### View Logs
```bash
# View logs for all services
docker-compose logs

# View logs for specific service
docker-compose logs backend
docker-compose logs frontend
```

### Stop Services
```bash
# Stop all services
docker-compose down

# Stop services and remove volumes
docker-compose down -v
```

### Rebuild Specific Service
```bash
# Rebuild only the frontend
docker-compose build frontend

# Rebuild and restart only the backend
docker-compose up --build -d backend
```

### Execute Commands in Container
```bash
# Run shell in frontend container
docker-compose exec frontend sh

# Run shell in backend container
docker-compose exec backend bash

# Run tests in backend container
docker-compose exec backend pytest
```

## Troubleshooting

### Port Already in Use
If you get port binding errors:
```bash
# Check what's using the ports
netstat -tulpn | grep :3000
netstat -tulpn | grep :8000

# Kill processes using the ports if needed
lsof -ti:3000 | xargs kill
lsof -ti:8000 | xargs kill
```

### Database Connection Issues
If the backend can't connect to the database:
1. Verify your DATABASE_URL in backend/.env is correct
2. For Neon PostgreSQL, ensure the connection string format is correct
3. Check that the database service is accessible

### Frontend Can't Reach Backend
If the frontend can't reach the backend API:
1. Check NEXT_PUBLIC_API_URL in frontend/.env
2. In containerized environment, it should typically be `http://backend:8000`

## Security Notes

- Never commit actual environment files with secrets
- Use Docker secrets for sensitive data in production
- Regularly update base images for security patches
- Scan images for vulnerabilities before production deployment