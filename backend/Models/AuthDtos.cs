namespace MediaHub.Api.Models;

public record LoginRequest(string Email, string Password, bool RememberMe = false);

public record RegisterRequest(string FullName, string Email, string Password);

public record ForgotPasswordRequest(string Email);

public record UserDto(
    string Id,
    string Name,
    string Email,
    string Role,
    string Team,
    string Title,
    string Color,
    string Initials
);

public record AuthResponse(string Token, UserDto User);
