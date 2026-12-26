namespace MediaHub.Api.Models;

public class AppUser
{
    public string Id { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;

    /// <summary>admin | lead | member | guest</summary>
    public string Role { get; set; } = "guest";

    /// <summary>all | design | photo | edit | none</summary>
    public string Team { get; set; } = "none";

    public string Title { get; set; } = string.Empty;
    public string Color { get; set; } = "#ff7043";
    public string Initials { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
