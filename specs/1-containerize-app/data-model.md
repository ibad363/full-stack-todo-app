# Data Model: Containerized Application Architecture

## Container Definitions

### Frontend Container
- **Image**: node:20-slim
- **Build Context**: ./frontend
- **Ports**: 3000 (mapped to host)
- **Environment Variables**:
  - NEXT_PUBLIC_API_URL: URL for backend API
  - NODE_ENV: development/production
- **Volumes** (dev): ./frontend:/app (hot reload)
- **Health Check**: HTTP GET to /api/health

### Backend Container
- **Image**: python:3.11-slim
- **Build Context**: ./backend
- **Ports**: 8000 (mapped to host)
- **Environment Variables**:
  - DATABASE_URL: Connection string for Neon PostgreSQL
  - PYTHONPATH: Application module path
  - ENVIRONMENT: development/production
- **Volumes** (dev): ./backend:/app (hot reload)
- **Health Check**: HTTP GET to /health

## Docker Compose Services

### Frontend Service
- **Service Name**: frontend
- **Dependencies**: backend (via health check)
- **Networks**: default (internal communication)
- **Environment**: NEXT_PUBLIC_API_URL=http://backend:8000
- **Restart Policy**: unless-stopped

### Backend Service
- **Service Name**: backend
- **Dependencies**: database (external or service)
- **Networks**: default (internal communication)
- **Environment**: DATABASE_URL (from external config)
- **Restart Policy**: unless-stopped

## Network Configuration

### Internal Network
- **Name**: app-network
- **Driver**: bridge
- **Services Connected**: frontend, backend
- **Access**: Internal service-to-service communication only

## Volume Mounts (Development)

### Frontend Volume
- **Host Path**: ./frontend
- **Container Path**: /app
- **Options**: Consistent (for hot reload)

### Backend Volume
- **Host Path**: ./backend
- **Container Path**: /app
- **Options**: Consistent (for hot reload)

## Environment Variable Schema

### Frontend Variables
- NEXT_PUBLIC_API_URL: string (required)
- NEXT_PUBLIC_APP_NAME: string (optional)
- NODE_EXTRA_CA_CERTS: string (optional)

### Backend Variables
- DATABASE_URL: string (required)
- SECRET_KEY: string (required)
- DEBUG: boolean (optional)
- LOG_LEVEL: string (optional)
- ALLOWED_HOSTS: string (optional)

## Health Check Endpoints

### Frontend Health Endpoint
- **Path**: /api/health
- **Method**: GET
- **Response**: 200 OK with status object
- **Timeout**: 30 seconds

### Backend Health Endpoint
- **Path**: /health
- **Method**: GET
- **Response**: 200 OK with status object
- **Timeout**: 30 seconds

## Build Configuration

### Frontend Build Args
- NEXT_PUBLIC_API_URL: string (build-time)
- NODE_ENV: string (build-time)

### Backend Build Args
- PYTHON_VERSION: string (build-time)
- INSTALL_DEV_DEPS: boolean (build-time)