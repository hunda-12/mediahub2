using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using MediaHub.Api.Models;
using Microsoft.IdentityModel.Tokens;

namespace MediaHub.Api.Services;

public class TokenService(IConfiguration config)
{
    public string CreateToken(AppUser user, bool rememberMe = false)
    {
        var key = config["Jwt:Key"] ?? throw new InvalidOperationException("Jwt:Key is missing.");
        var issuer = config["Jwt:Issuer"] ?? "MediaHub.Api";
        var audience = config["Jwt:Audience"] ?? "MediaHub.Client";
        var expiresMinutes = config.GetValue("Jwt:ExpiresMinutes", 720);
        if (rememberMe) expiresMinutes = Math.Max(expiresMinutes, 60 * 24 * 14);

        var claims = new[]
        {
            new Claim(JwtRegisteredClaimNames.Sub, user.Id),
            new Claim(JwtRegisteredClaimNames.Email, user.Email),
            new Claim(ClaimTypes.NameIdentifier, user.Id),
            new Claim(ClaimTypes.Name, user.Name),
            new Claim(ClaimTypes.Role, user.Role),
            new Claim("team", user.Team),
        };

        var credentials = new SigningCredentials(
            new SymmetricSecurityKey(Encoding.UTF8.GetBytes(key)),
            SecurityAlgorithms.HmacSha256
        );

        var token = new JwtSecurityToken(
            issuer: issuer,
            audience: audience,
            claims: claims,
            expires: DateTime.UtcNow.AddMinutes(expiresMinutes),
            signingCredentials: credentials
        );

        return new JwtSecurityTokenHandler().WriteToken(token);
    }
}
