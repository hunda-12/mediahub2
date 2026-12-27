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
front end/
  lib/
    main.dart               entry point
    app.dart                app root, routing, overlays
    theme/, data/, screens/ Flutter app implementation
  assets/, icons/           app images, fonts, and icons
  prototype/                browser prototype
  backend/
    MediaHub.Api.csproj     ASP.NET Core 9 Web API project
    Program.cs              SQLite, CORS, JWT auth, static hosting
    Data/, Controllers/     database and API implementation
  docs/screenshots/         Desktop and mobile screenshots
.github/workflows/          GitHub Actions (kept at repository root)
commits and github shit/    space for commit and GitHub notes
```

## Run Locally

### 1. Start the Backend (ASP.NET Core 9 + SQLite)

```powershell
cd "front end/backend"
dotnet run --urls http://127.0.0.1:5000
```

On first run, `mediahub.db` is created automatically with an empty `Tasks` table and 1 seeded account per role (`admin`, `lead`, `member`, `guest`).

### 2. Run the Flutter App

```powershell
cd "front end"
flutter pub get
flutter run -d chrome
```

Or build for web:

```powershell
flutter build web --release
```

## Hosting as a Website

This repository includes `../.github/workflows/preview.yml`, which automatically builds Flutter Web (`--base-href /mediahub2/`) and deploys it to **GitHub Pages** whenever you push to `main`.

GitHub Pages only hosts the frontend. To save tasks and share them across accounts, deploy the ASP.NET backend with persistent database storage, then add a GitHub Actions repository variable named `MEDIAHUB_API_URL` with the backend's HTTPS base URL. The backend must allow the Pages origin in `Cors:AllowedOrigins`. Until that API is configured and reachable, task creation reports an error instead of creating a temporary task that disappears on sign-out.

To activate the website:
1. Open https://github.com/hunda-12/mediahub2/settings/pages
2. Under **Build and deployment → Source**, select **GitHub Actions**.
3. Wait for the **Web preview** workflow to finish, then visit **https://hunda-12.github.io/mediahub2/**.
