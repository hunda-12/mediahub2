<img src="icons/readme-icon.png" width="88" align="left" alt="MediaHub icon" hspace="16" vspace="4">

# MediaHub

MediaHub is a school media team workspace built with **Flutter** (Web, Android, Windows) and an **ASP.NET Core 9 (C#) + SQLite** backend. It includes role-based dashboards, Tree Task creation with department-filtered Team Leader subtask assignment, a glassmorphic Login / Signup / Guest flow, shared library, approvals, AI assistant, and learning center.

## Live Website (GitHub Pages)

Once GitHub Pages is enabled in the repository settings (**Settings → Pages → Source: GitHub Actions**), the hosted web preview deploys automatically on every push to `main`:

- **Website URL:** https://hunda-12.github.io/mediahub2/

## Screenshots

### Desktop

![Sign in](docs/screenshots/01-signin-desktop.png)
![Home](docs/screenshots/02-home-desktop.png)
![Tasks](docs/screenshots/03-tasks-desktop.png)
![Task detail](docs/screenshots/04-task-detail-desktop.png)
![Library](docs/screenshots/05-library-desktop.png)
![Admin overview](docs/screenshots/06-admin-desktop.png)
![Assistant](docs/screenshots/07-assistant-desktop.png)

### Mobile

![Home on a phone](docs/screenshots/08-home-mobile.png)
![Tasks on a phone](docs/screenshots/09-tasks-mobile.png)

## Key Features

- **Unified Dark Neon Theme** — Centralized design tokens (`lib/theme/tokens.dart`) using `#171421` background, `#100F16` deep surface, `#242031` cards, `#2B2638` secondary surfaces, and the signature `linear-gradient(120deg, #FF7043, #FF3D75, #B84DE8)` gradient.
- **Glassmorphic Authentication** — Redesigned Login & Signup screen with frosted card, overlapping 3D gradient spheres, password visibility toggle, remember me, forgot password, and **Continue as Guest** straight into the Learning Center.
- **Tree Tasks & Subtask Distribution** — Miss Maha (`admin`) can create Normal Tasks or Tree Tasks with unlimited independent subtasks, each assigned to a department (`Photography`, `Graphic Design`, `Video Editing`) and its corresponding Team Leader. Leaders receive only their own subtasks in **Tasks Received from Miss Maha** and publish them to **Available Tasks** for their department.
- **ASP.NET Core 9 + SQLite Backend (`backend/`)** — REST API with EF Core SQLite (`mediahub.db`), PBKDF2 password hashing, JWT authentication, and persistent storage for users and tasks.
- **Role-Based Dashboards** — Tailored workspaces for Admin, Team Leaders, Members, and Guests.
- **Library, Team, Approvals, Assistant & Learning Center** — Full media team collaboration suite.

## Project Structure

```text
lib/
  main.dart                 entry point
  app.dart                  app root, routing, overlays
  theme/tokens.dart         centralized MediaHub palette & gradients
  data/models.dart          Person, Team, Task, Subtask, Asset models
  data/seed.dart            team definitions & library seed metadata
  services/api_client.dart  HTTP client for the ASP.NET Core backend
  state/app_state.dart      state management, Tree Task logic, API sync
  screens/                  signin, home, tasks, create_task, task_detail,
                            library, team, assistant, admin, requests,
                            course, status, apply, profile
backend/
  MediaHub.Api.csproj       ASP.NET Core 9 Web API project
  Program.cs                SQLite, CORS, JWT auth, static hosting
  Data/AppDbContext.cs      EF Core DbContext (Users & Tasks tables)
  Data/DbSeeder.cs          Seeds 1 account per role (admin/lead/member/guest)
  Controllers/AuthController.cs   Login, register, guest, forgot-password, users
  Controllers/TasksController.cs  CRUD & workflow endpoints for tasks/subtasks
  Services/TokenService.cs  JWT token generator
  wwwroot/login.html        Glassmorphic Login/Signup page served by ASP.NET
docs/screenshots/           Desktop and mobile screenshots
```

## Run Locally

### 1. Start the Backend (ASP.NET Core 9 + SQLite)

```powershell
cd backend
dotnet run --urls http://127.0.0.1:5000
```

On first run, `mediahub.db` is created automatically with an empty `Tasks` table and 1 seeded account per role (`admin`, `lead`, `member`, `guest`).

### 2. Run the Flutter App

```powershell
flutter pub get
flutter run -d chrome
```

Or build for web:

```powershell
flutter build web --release
```

## Hosting as a Website

This repository includes `.github/workflows/preview.yml`, which automatically builds Flutter Web (`--base-href /mediahub2/`) and deploys it to **GitHub Pages** whenever you push to `main`.

To activate the website:
1. Open https://github.com/hunda-12/mediahub2/settings/pages
2. Under **Build and deployment → Source**, select **GitHub Actions**.
3. Wait for the **Web preview** workflow to finish, then visit **https://hunda-12.github.io/mediahub2/**.
