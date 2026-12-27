using MediaHub.Api.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace MediaHub.Api.Data;

public static class DbSeeder
{
    public static async Task SeedAsync(AppDbContext db, IConfiguration config)
    {
        await db.Database.EnsureCreatedAsync();

        var hasher = new PasswordHasher<AppUser>();

        // 1 account for every application role (admin, lead, member, guest).
        // Passwords are stored strictly as PBKDF2 hashes in SQLite.
        var roleAccounts = new (AppUser User, string Password)[]
        {
            (
                new AppUser
                {
                    Id = "maha",
                    Name = "Miss Maha Hassan",
                    Email = "maha@mediahub.edu",
                    Role = "admin",
                    Team = "all",
                    Title = "Media Program Director",
                    Color = "#ff7043",
                    Initials = "MH",
                },
                Environment.GetEnvironmentVariable("MEDIAHUB_ADMIN_PASSWORD") ?? "Admin@2026"
            ),
            (
                new AppUser
                {
                    Id = "omar",
                    Name = "Omar Khaled",
                    Email = "omar@mediahub.edu",
                    Role = "lead",
                    Team = "design",
                    Title = "Graphic Design Lead",
                    Color = "#ff3d75",
                    Initials = "OK",
                },
                Environment.GetEnvironmentVariable("MEDIAHUB_LEAD_PASSWORD") ?? "Lead@2026"
            ),
            (
                new AppUser
                {
                    Id = "salma",
                    Name = "Salma Tamer",
                    Email = "salma@mediahub.edu",
                    Role = "member",
                    Team = "design",
                    Title = "Graphic Designer",
                    Color = "#b84de8",
                    Initials = "ST",
                },
                Environment.GetEnvironmentVariable("MEDIAHUB_MEMBER_PASSWORD") ?? "Member@2026"
            ),
            (
                new AppUser
                {
                    Id = "hamza",
                    Name = "Hamza Moustafa",
                    Email = "hamza@mediahub.edu",
                    Role = "guest",
                    Team = "none",
                    Title = "Grade 12 · Guest",
                    Color = "#6b7280",
                    Initials = "HM",
                },
                Environment.GetEnvironmentVariable("MEDIAHUB_GUEST_PASSWORD") ?? "Guest@2026"
            ),
        };

        foreach (var (user, password) in roleAccounts)
        {
            var existing = await db.Users.FirstOrDefaultAsync(u => u.Id == user.Id || u.Email == user.Email);
            if (existing is null)
            {
                user.PasswordHash = hasher.HashPassword(user, password);
                db.Users.Add(user);
            }
            else
            {
                existing.Name = user.Name;
                existing.Email = user.Email;
                existing.Role = user.Role;
                existing.Team = user.Team;
                existing.Title = user.Title;
                existing.Color = user.Color;
                existing.Initials = user.Initials;
                existing.PasswordHash = hasher.HashPassword(existing, password);
            }
        }

        // Remove any extra accounts not in the 4 role accounts so the DB has
        // strictly 1 account per role (plus any users registered later via signup).
        var keepIds = roleAccounts.Select(a => a.User.Id).ToHashSet();
        var oldSeedExtras = await db.Users
            .Where(u => !keepIds.Contains(u.Id) && u.Email.EndsWith("@mediahub.edu"))
            .ToListAsync();
        if (oldSeedExtras.Count > 0)
            db.Users.RemoveRange(oldSeedExtras);

        await db.SaveChangesAsync();
    }
}
