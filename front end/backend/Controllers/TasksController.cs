using System.Security.Claims;
using MediaHub.Api.Data;
using MediaHub.Api.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace MediaHub.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class TasksController(AppDbContext db) : ControllerBase
{
    private static string FmtDue(string? iso)
    {
        if (string.IsNullOrWhiteSpace(iso)) return "No deadline";
        if (!DateTime.TryParse($"{iso}T12:00:00", out var d)) return "No deadline";
        string[] wd = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        string[] mo = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        return $"{wd[(int)d.DayOfWeek]} {d.Day} {mo[d.Month - 1]}";
    }

    private static string NowLabel()
    {
        var d = DateTime.Now;
        return $"Today {d.Hour:D2}:{d.Minute:D2}";
    }

    private static List<TaskDto> BuildDtos(List<TaskEntity> all)
    {
        var childrenByParent = all
            .Where(t => !string.IsNullOrEmpty(t.ParentId))
            .GroupBy(t => t.ParentId)
            .ToDictionary(g => g.Key, g => g.OrderBy(c => c.TreePos).ToList());

        return all
            .OrderByDescending(t => t.CreatedAt)
            .ThenBy(t => t.TreePos)
            .Select(t =>
            {
                var teams = string.IsNullOrWhiteSpace(t.TeamsCsv)
                    ? new List<string>()
                    : t.TeamsCsv.Split(',', StringSplitOptions.RemoveEmptyEntries).ToList();

                var subs = t.Type == "tree" && childrenByParent.TryGetValue(t.Id, out var kids)
                    ? kids.Select(k => new SubtaskDto(
                        Id: k.Id.Contains('-') ? k.Id.Split('-').Last() : k.Id,
                        Title: k.Title,
                        Desc: k.Desc,
                        Team: k.Team,
                        LeaderId: k.LeaderId,
                        Due: k.Due,
                        Deadline: k.Deadline,
                        Priority: k.Priority,
                        Assignee: k.Assignee ?? string.Empty,
                        Status: k.Status
                    )).ToList()
                    : new List<SubtaskDto>();

                return new TaskDto(
                    t.Id, t.Type, t.Team, t.Title, t.Desc, t.Assignee, t.Status,
                    t.Priority, t.Deadline, t.Due, t.Image, teams,
                    t.LeaderId, t.MemberId, t.LeaderStatus, t.FinalStatus,
                    t.Versions, t.Submitted, t.LeaderNote, t.MemberNote, t.FinalNote,
                    t.ParentId, t.TreePos, subs
                );
            })
            .ToList();
    }

    private async Task SyncParentStatusAsync(TaskEntity child)
    {
        if (string.IsNullOrEmpty(child.ParentId)) return;
        var parent = await db.Tasks.FindAsync(child.ParentId);
        if (parent is null) return;

        var kids = await db.Tasks.Where(t => t.ParentId == parent.Id).ToListAsync();
        if (kids.Count == 0) return;

        if (kids.All(k => k.Status == "done"))
            parent.Status = parent.FinalStatus == "approved" ? "done" : "review";
        else if (kids.Any(k => k.Status == "review"))
            parent.Status = "review";
        else
            parent.Status = "progress";
    }

    [HttpGet]
    public async Task<ActionResult<List<TaskDto>>> GetAll()
    {
        var all = await db.Tasks.ToListAsync();
        return Ok(BuildDtos(all));
    }

    [HttpPost]
    [Authorize]
    public async Task<ActionResult<List<TaskDto>>> Create([FromBody] CreateTaskRequest req)
    {
        var title = (req.Title ?? string.Empty).Trim();
        if (string.IsNullOrEmpty(title))
            return BadRequest(new { message = "Task title is required." });

        var role = User.FindFirstValue(ClaimTypes.Role) ?? "guest";
        if (role != "admin" && role != "lead")
            return Forbid();

        var isTree = req.Type == "tree";
        if (isTree && role != "admin")
            return StatusCode(403, new { message = "Only Miss Maha can create Tree Tasks." });

        var id = $"t{DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()}";
        var due = req.Due?.Trim() ?? string.Empty;
        var priority = string.IsNullOrWhiteSpace(req.Priority) ? "medium" : req.Priority;
        var desc = string.IsNullOrWhiteSpace(req.Desc) ? "No description yet." : req.Desc.Trim();

        var validSubtasks = (isTree && req.Subtasks is not null)
            ? req.Subtasks.Where(s => !string.IsNullOrWhiteSpace(s.Title)).ToList()
            : new List<CreateSubtaskRequest>();

        var parentTeams = new List<string>();
        var created = new List<TaskEntity>();

        if (isTree)
        {
            for (var i = 0; i < validSubtasks.Count; i++)
            {
                var sd = validSubtasks[i];
                var deptId = string.IsNullOrWhiteSpace(sd.Team) ? req.Team : sd.Team.Trim();
                if (!parentTeams.Contains(deptId)) parentTeams.Add(deptId);

                var leaderId = sd.LeaderId?.Trim() ?? string.Empty;
                if (string.IsNullOrEmpty(leaderId))
                {
                    var leadUser = await db.Users.FirstOrDefaultAsync(u => u.Role == "lead" && u.Team == deptId);
                    leaderId = leadUser?.Id ?? string.Empty;
                }

                var subDue = !string.IsNullOrWhiteSpace(sd.Due) ? sd.Due!.Trim() : due;
                created.Add(new TaskEntity
                {
                    Id = $"{id}-s{i + 1}",
                    Type = "normal",
                    Team = deptId,
                    Title = sd.Title.Trim(),
                    Desc = string.IsNullOrWhiteSpace(sd.Desc) ? "No description yet." : sd.Desc.Trim(),
                    Assignee = null,
                    MemberId = string.Empty,
                    LeaderId = leaderId,
                    Status = "assigned_to_leader",
                    LeaderStatus = "none",
                    FinalStatus = "none",
                    Priority = string.IsNullOrWhiteSpace(sd.Priority) ? priority : sd.Priority!,
                    Due = subDue,
                    Deadline = FmtDue(subDue),
                    ParentId = id,
                    TreePos = i + 1,
                    CreatedAt = DateTime.UtcNow,
                });
            }
            if (parentTeams.Count == 0) parentTeams.Add(string.IsNullOrWhiteSpace(req.Team) ? "design" : req.Team);
        }

        var parent = new TaskEntity
        {
            Id = id,
            Type = isTree ? "tree" : "normal",
            Team = isTree ? parentTeams[0] : (string.IsNullOrWhiteSpace(req.Team) ? "design" : req.Team),
            Title = title,
            Desc = desc,
            Assignee = null,
            Status = "progress",
            Priority = priority,
            Due = due,
            Deadline = FmtDue(due),
            Image = "assets/img/shoot-bookfair.jpg",
            TeamsCsv = isTree ? string.Join(',', parentTeams) : string.Empty,
            CreatedAt = DateTime.UtcNow,
        };

        db.Tasks.Add(parent);
        if (created.Count > 0) db.Tasks.AddRange(created);
        await db.SaveChangesAsync();

        var all = await db.Tasks.ToListAsync();
        return Ok(BuildDtos(all));
    }

    [HttpPost("{id}/publish")]
    [Authorize]
    public async Task<ActionResult<List<TaskDto>>> Publish(string id)
    {
        var task = await db.Tasks.FindAsync(id);
        if (task is null) return NotFound(new { message = "Task not found." });

        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? string.Empty;
        var role = User.FindFirstValue(ClaimTypes.Role) ?? string.Empty;
        var team = User.FindFirst("team")?.Value ?? string.Empty;

        if (role != "lead" || task.Team != team || (!string.IsNullOrEmpty(task.LeaderId) && task.LeaderId != userId))
            return StatusCode(403, new { message = "Only the assigned Team Leader can publish this subtask." });

        if (task.Status != "assigned_to_leader")
            return BadRequest(new { message = "Subtask is already published." });

        task.Status = "available";
        await SyncParentStatusAsync(task);
        await db.SaveChangesAsync();

        return Ok(BuildDtos(await db.Tasks.ToListAsync()));
    }

    [HttpPost("{id}/claim")]
    [Authorize]
    public async Task<ActionResult<List<TaskDto>>> Claim(string id)
    {
        var task = await db.Tasks.FindAsync(id);
        if (task is null) return NotFound(new { message = "Task not found." });

        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? string.Empty;
        var role = User.FindFirstValue(ClaimTypes.Role) ?? string.Empty;
        var team = User.FindFirst("team")?.Value ?? string.Empty;

        if (task.Type == "tree")
            return BadRequest(new { message = "A tree task is not claimed — pick up one of its subtasks." });
        if (task.Status == "assigned_to_leader")
            return BadRequest(new { message = "This subtask has not been published to Available Tasks yet." });
        if (role != "admin" && task.Team != team)
            return StatusCode(403, new { message = "Only members of this department can claim this task." });
        if (!string.IsNullOrEmpty(task.Assignee))
            return BadRequest(new { message = "Task is already claimed." });

        task.Assignee = userId;
        task.MemberId = userId;
        task.Status = "progress";
        await SyncParentStatusAsync(task);
        await db.SaveChangesAsync();

        return Ok(BuildDtos(await db.Tasks.ToListAsync()));
    }

    [HttpPost("{id}/release")]
    [Authorize]
    public async Task<ActionResult<List<TaskDto>>> Release(string id)
    {
        var task = await db.Tasks.FindAsync(id);
        if (task is null) return NotFound(new { message = "Task not found." });

        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? string.Empty;
        var role = User.FindFirstValue(ClaimTypes.Role) ?? string.Empty;

        if (task.Assignee != userId && role != "admin" && role != "lead")
            return Forbid();

        if (task.LeaderStatus != "none" || task.FinalStatus != "none")
        {
            task.LeaderStatus = "none";
            task.FinalStatus = "none";
            task.Status = "progress";
        }
        task.Assignee = null;
        await SyncParentStatusAsync(task);
        await db.SaveChangesAsync();

        return Ok(BuildDtos(await db.Tasks.ToListAsync()));
    }

    [HttpPost("{id}/submit")]
    [Authorize]
    public async Task<ActionResult<List<TaskDto>>> Submit(string id)
    {
        var task = await db.Tasks.FindAsync(id);
        if (task is null) return NotFound(new { message = "Task not found." });

        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? string.Empty;
        var role = User.FindFirstValue(ClaimTypes.Role) ?? string.Empty;
        var team = User.FindFirst("team")?.Value ?? string.Empty;

        if (task.LeaderStatus == "revision" || task.FinalStatus == "revision")
            task.Versions++;

        task.Status = "review";
        task.Submitted = NowLabel();

        var ownWork = task.Assignee == userId && role == "lead" && task.Team == team;
        if (ownWork)
        {
            task.LeaderStatus = "approved";
            task.LeaderNote = "Sent straight to Miss Maha: the person who did the work leads the team.";
            task.FinalStatus = "awaiting";
        }
        else
        {
            task.LeaderStatus = "pending";
        }

        await SyncParentStatusAsync(task);
        await db.SaveChangesAsync();

        return Ok(BuildDtos(await db.Tasks.ToListAsync()));
    }

    [HttpPost("{id}/leader-decide")]
    [Authorize]
    public async Task<ActionResult<List<TaskDto>>> LeaderDecide(string id, [FromBody] DecisionRequest req)
    {
        var task = await db.Tasks.FindAsync(id);
        if (task is null) return NotFound(new { message = "Task not found." });

        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier) ?? string.Empty;
        if (req.Approve && task.Assignee == userId)
            return BadRequest(new { message = "You cannot approve your own work." });

        if (req.Approve)
        {
            task.LeaderStatus = "approved";
            task.LeaderNote = string.IsNullOrWhiteSpace(req.Note) ? "Approved by the team leader." : req.Note.Trim();
            task.FinalStatus = "awaiting";
            task.Status = "review";
        }
        else
        {
            task.LeaderStatus = "revision";
            task.FinalStatus = "none";
            task.Status = "progress";
            task.LeaderNote = string.IsNullOrWhiteSpace(req.Note) ? "Sent back for revision." : req.Note.Trim();
        }

        await SyncParentStatusAsync(task);
        await db.SaveChangesAsync();

        return Ok(BuildDtos(await db.Tasks.ToListAsync()));
    }

    [HttpPost("{id}/final-decide")]
    [Authorize]
    public async Task<ActionResult<List<TaskDto>>> FinalDecide(string id, [FromBody] DecisionRequest req)
    {
        var role = User.FindFirstValue(ClaimTypes.Role) ?? string.Empty;
        if (role != "admin")
            return Forbid();

        var task = await db.Tasks.FindAsync(id);
        if (task is null) return NotFound(new { message = "Task not found." });

        if (req.Approve)
        {
            task.FinalStatus = "approved";
            task.Status = "done";
            if (!string.IsNullOrWhiteSpace(req.Note))
                task.FinalNote = req.Note.Trim();
        }
        else
        {
            task.FinalStatus = "revision";
            task.LeaderStatus = "pending";
            task.Status = "review";
            task.FinalNote = req.Note?.Trim() ?? string.Empty;
        }

        await SyncParentStatusAsync(task);
        await db.SaveChangesAsync();

        return Ok(BuildDtos(await db.Tasks.ToListAsync()));
    }
}
