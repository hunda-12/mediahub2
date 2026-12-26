namespace MediaHub.Api.Models;

public record CreateSubtaskRequest(
    string Title,
    string? Desc,
    string Team,
    string? LeaderId,
    string? Due,
    string? Priority
);

public record CreateTaskRequest(
    string Title,
    string? Desc,
    string Type,
    string Team,
    string? Due,
    string? Priority,
    List<CreateSubtaskRequest>? Subtasks
);

public record DecisionRequest(bool Approve, string? Note);

public record SubtaskDto(
    string Id,
    string Title,
    string Desc,
    string Team,
    string LeaderId,
    string Due,
    string Deadline,
    string Priority,
    string Assignee,
    string Status
);

public record TaskDto(
    string Id,
    string Type,
    string Team,
    string Title,
    string Desc,
    string? Assignee,
    string Status,
    string Priority,
    string Deadline,
    string Due,
    string? Image,
    List<string> Teams,
    string LeaderId,
    string MemberId,
    string LeaderStatus,
    string FinalStatus,
    int Versions,
    string Submitted,
    string LeaderNote,
    string MemberNote,
    string FinalNote,
    string ParentId,
    int TreePos,
    List<SubtaskDto> Subtasks
);
