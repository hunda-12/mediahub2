# MediaHub ASP.NET Core Backend

C# ASP.NET Core 9 API with a local **SQLite** database (`mediahub.db`), **JWT authentication**, password hashing (`PasswordHasher<AppUser>`), and a matching glassmorphic **Login / Signup** page.

## Run Locally

```powershell
cd "front end/backend"
dotnet run
```

On first startup:
- EF Core automatically creates the local SQLite database file: `front end/backend/mediahub.db`.
- `DbSeeder` seeds all MediaHub roster accounts (`maha`, `omar`, `nour`, `youssef`, `salma`, `ali`, `jana`, `ziad`, `mariam`, `kareem`, `hamza`, `laila`) with hashed passwords.
- You can override the seed password with the environment variable `MEDIAHUB_DEV_PASSWORD`.

For a hosted frontend, configure the API base URL in the frontend build as `API_BASE_URL` (the GitHub Pages workflow reads the `MEDIAHUB_API_URL` repository variable). Set `Cors:AllowedOrigins` on the API to the frontend's origin, and use persistent database storage so saved tasks survive backend restarts.

## Endpoints

| Method | Route | Description |
|--------|-------|-------------|
| `GET` | `/login` | Serves the glassmorphic MediaHub login/signup page |
| `POST` | `/api/auth/login` | Verifies email + hashed password, returns JWT + user |
| `POST` | `/api/auth/register` | Creates a new `guest` user in SQLite, returns JWT + user |
| `POST` | `/api/auth/forgot-password` | Validates account existence for reset |
| `POST` | `/api/auth/guest` | Issues a JWT for guest learning-mode access |
| `GET` | `/api/auth/me` | Protected endpoint returning current user from JWT |
