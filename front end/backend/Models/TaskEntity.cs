namespace MediaHub.Api.Models;

public class TaskEntity
{
    public string Id { get; set; } = string.Empty;

    /// <summary>normal | tree</summary>
    public string Type { get; set; } = "normal";

    /// <summary>design | photo | edit</summary>
    public string Team { get; set; } = "design";

    public string Title { get; set; } = string.Empty;
    public string Desc { get; set; } = string.Empty;
    public string? Assignee { get; set; }

    /// <summary>assigned_to_leader | available | progress | review | done</summary>
    public string Status { get; set; } = "progress";

    public string Priority { get; set; } = "medium";
    public string Deadline { get; set; } = "No deadline";
    public string Due { get; set; } = string.Empty;
    public string? Image { get; set; }

    /// <summary>Comma-separated department IDs for tree tasks (e.g. "photo,edit,design").</summary>
    public string TeamsCsv { get; set; } = string.Empty;

    public string LeaderId { get; set; } = string.Empty;
    public string MemberId { get; set; } = string.Empty;
    public string LeaderStatus { get; set; } = "none";
    public string FinalStatus { get; set; } = "none";
    public int Versions { get; set; } = 1;
    public string Submitted { get; set; } = string.Empty;
    public string LeaderNote { get; set; } = string.Empty;
    public string MemberNote { get; set; } = string.Empty;
    public string FinalNote { get; set; } = string.Empty;

    public string ParentId { get; set; } = string.Empty;
    public int TreePos { get; set; } = 0;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
