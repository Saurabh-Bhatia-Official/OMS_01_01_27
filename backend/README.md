# OMS Backend

Spring Boot 3.5.7 REST API backend for the Office Management System (OMS), integrated with **Neon PostgreSQL** (Flyway + HikariCP + Spring Data JPA), **Spring Security + JWT + BCrypt**, and **Cloudinary** image/document storage.

## Prerequisites

- Java 17+
- Maven 3.9+
- Neon PostgreSQL database (`sslmode=require`)
- Cloudinary account (`cloud_name`, `api_key`, `api_secret`)

## Environment Configuration

Copy the repository root `.env.example` to `.env` (never commit `.env`) and export or load the environment variables before starting the backend:

- `NEON_DB_HOST`, `NEON_DB_NAME`, `NEON_DB_USERNAME`, `NEON_DB_PASSWORD` (or full `NEON_DB_URL`)
- `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`
- `JWT_SECRET` (minimum 32 characters)
- `SERVER_PORT` (default `8080`)
- `CORS_ALLOWED_ORIGINS` (default allows localhost/127.0.0.1 Flutter origins)

## Run locally

From `backend/`:

```powershell
mvn spring-boot:run
```

On first startup against Neon PostgreSQL, Flyway executes `V1__init_schema.sql` and `DataSeeder` seeds baseline OMS offices, users (BCrypt hashed), employees, activities, tasks, meetings, and notices if the `offices` table is empty.

## Build and test

```powershell
mvn test
```

## Postman Collection

Import `backend/postman/OMS_API_Collection.json` into Postman to test all endpoints.
