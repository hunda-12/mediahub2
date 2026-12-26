using System.Security.Claims;
using System.Text.RegularExpressions;
using MediaHub.Api.Data;
using MediaHub.Api.Models;
using MediaHub.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace MediaHub.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class AuthController(AppDbContext db, TokenService tokens) : ControllerBase
{
    private readonly PasswordHasher<AppUser> _hasher = new();

    private static UserDto ToDto(AppUser u) =>
        new(u.Id, u.Name, u.Email, u.Role, u.Team, u.Title, u.Color, u.Initials);

    [HttpPost("login")]
    public async Task<ActionResult<AuthResponse>> Login([FromBody] LoginRequest req)
    {
        var raw = (req.Email ?? string.Empty).Trim().ToLowerInvariant();
        if (string.IsNullOrEmpty(raw))
            return BadRequest(new { message = "Please enter your email address." });

        if (string.IsNullOrEmpty(req.Password))
            return BadRequest(new { message = "Please enter your password." });

        var localPart = raw.Contains('@') ? raw.Split('@')[0] : raw;
        var user = await db.Users.FirstOrDefaultAsync(u =>
            u.Email.ToLower() == raw || u.Id.ToLower() == localPart);

        if (user is null)
            return Unauthorized(new { message = "Invalid email or password." });

        var verify = _hasher.VerifyHashedPassword(user, user.PasswordHash, req.Password);
        if (verify == PasswordVerificationResult.Failed)
            return Unauthorized(new { message = "Invalid email or password." });

        var token = tokens.CreateToken(user, req.RememberMe);
        return Ok(new AuthResponse(token, ToDto(user)));
    }

    [HttpPost("register")]
    public async Task<ActionResult<AuthResponse>> Register([FromBody] RegisterRequest req)
    {
        var name = (req.FullName ?? string.Empty).Trim();
        var email = (req.Email ?? string.Empty).Trim().ToLowerInvariant();
        var password = req.Password ?? string.Empty;

        if (string.IsNullOrWhiteSpace(name))
            return BadRequest(new { message = "Please enter your full name." });

        if (string.IsNullOrWhiteSpace(email) || !email.Contains('@'))
            return BadRequest(new { message = "Please enter a valid email address." });

        if (password.Length < 6)
            return BadRequest(new { message = "Password must be at least 6 characters." });

        if (await db.Users.AnyAsync(u => u.Email.ToLower() == email))
            return Conflict(new { message = "An account with this email already exists." });

        var baseId = Regex.Replace(email.Split('@')[0], "[^a-z0-9]", "");
        var id = string.IsNullOrEmpty(baseId) ? $"user{Guid.NewGuid():N}"[..8] : baseId;
        var suffix = 1;
        while (await db.Users.AnyAsync(u => u.Id == id))
        {
            id = $"{baseId}{suffix++}";
        }

        var parts = name.Split(' ', StringSplitOptions.RemoveEmptyEntries);
        var initials = parts.Length >= 2
            ? $"{parts[0][0]}{parts[^1][0]}".ToUpperInvariant()
            : name[..Math.Min(2, name.Length)].ToUpperInvariant();

        var user = new AppUser
        {
            Id = id,
            Name = name,
            Email = email,
            Role = "guest",
            Team = "none",
            Title = "Media Team Applicant",
            Color = "#ff7043",
            Initials = initials,
            CreatedAt = DateTime.UtcNow,
        };
        user.PasswordHash = _hasher.HashPassword(user, password);

        db.Users.Add(user);
        await db.SaveChangesAsync();

        var token = tokens.CreateToken(user);
        return Created($"/api/auth/me", new AuthResponse(token, ToDto(user)));
    }

    [HttpPost("forgot-password")]
    public async Task<IActionResult> ForgotPassword([FromBody] ForgotPasswordRequest req)
    {
        var raw = (req.Email ?? string.Empty).Trim().ToLowerInvariant();
        if (string.IsNullOrEmpty(raw))
            return BadRequest(new { message = "Please enter your email address first." });

        var exists = await db.Users.AnyAsync(u => u.Email.ToLower() == raw);
        if (!exists)
            return NotFound(new { message = "No account found matching that email address." });

        return Ok(new { message = "Password reset instructions have been sent." });
    }

    [Authorize]
    [HttpGet("me")]
    public async Task<ActionResult<UserDto>> Me()
    {
        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (string.IsNullOrEmpty(userId))
            return Unauthorized();

        var user = await db.Users.FindAsync(userId);
        if (user is null)
            return NotFound();

        return Ok(ToDto(user));
    }

    [HttpGet("users")]
    public async Task<ActionResult<List<UserDto>>> Users()
    {
        var list = await db.Users.OrderBy(u => u.Name).ToListAsync();
        return Ok(list.Select(ToDto).ToList());
    }

    [HttpPost("guest")]
    public async Task<ActionResult<AuthResponse>> Guest()
    {
        var guest = await db.Users.FirstOrDefaultAsync(u => u.Role == "guest");
        if (guest is null)
            return NotFound(new { message = "Guest access is currently unavailable." });

        var token = tokens.CreateToken(guest);
        return Ok(new AuthResponse(token, ToDto(guest)));
    }
}
