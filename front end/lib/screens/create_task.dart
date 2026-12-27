import 'package:flutter/material.dart';

import '../app.dart';
import '../data/models.dart';
import '../data/seed.dart';
import '../shell/shell.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';

/// The full create-task page.
/// - Only Miss Maha (`admin`) can create Tree Tasks and their subtasks.
/// - Normal tasks go unowned into the department open pool.
/// - Tree tasks distribute each independent subtask to its assigned Team Leader.
class CreateTaskScreen extends StatefulWidget {
  const CreateTaskScreen({super.key});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _SubtaskControllers {
  _SubtaskControllers({required String title, required String desc})
      : title = TextEditingController(text: title),
        desc = TextEditingController(text: desc);

  final TextEditingController title;
  final TextEditingController desc;

  void dispose() {
    title.dispose();
    desc.dispose();
  }
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  static const List<String> _deptOrder = ['photo', 'design', 'edit'];

  static String _deptLabel(String id) {
    switch (id) {
      case 'photo':
        return 'Photography';
      case 'design':
        return 'Graphic Design';
      case 'edit':
        return 'Video Editing';
    }
    return Seed.teams[id]?.name ?? id;
  }

  late TextEditingController _title;
  late TextEditingController _desc;
  ComposeDraft? _draft;
  final List<_SubtaskControllers> _subControllers = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppStateScope.of(context);
    final draft = state.compose ?? (state.compose = ComposeDraft());
    if (state.user?.role != 'admin' && draft.type == 'tree') {
      draft.type = 'normal';
    }
    if (!identical(draft, _draft)) {
      _draft = draft;
      _title = TextEditingController(text: draft.title);
      _desc = TextEditingController(text: draft.desc);
      for (final c in _subControllers) {
        c.dispose();
      }
      _subControllers
        ..clear()
        ..addAll(
          draft.subtasks.map(
            (sd) => _SubtaskControllers(title: sd.title, desc: sd.desc),
          ),
        );
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    for (final c in _subControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addSubtask(AppState state) {
    final draft = _draft!;
    final dept = _deptOrder[draft.subtasks.length % _deptOrder.length];
    final leaders = state.leadersForTeam(dept);
    final sd = SubtaskDraft(
      team: dept,
      leaderId: leaders.isNotEmpty ? leaders.first.id : '',
      due: draft.due,
      priority: draft.priority,
    );
    setState(() {
      draft.subtasks.add(sd);
      _subControllers.add(_SubtaskControllers(title: sd.title, desc: sd.desc));
    });
  }

  void _removeSubtask(int i) {
    setState(() {
      _draft!.subtasks.removeAt(i);
      _subControllers.removeAt(i).dispose();
    });
  }

  void _changeSubtaskDept(AppState state, int i, String dept) {
    final sd = _draft!.subtasks[i];
    final leaders = state.leadersForTeam(dept);
    setState(() {
      sd.team = dept;
      sd.leaderId = leaders.isNotEmpty ? leaders.first.id : '';
    });
  }

  bool _canSubmit(ComposeDraft draft, bool isTree) {
    if (draft.title.trim().isEmpty) return false;
    if (!isTree) return true;
    for (final sd in draft.subtasks) {
      if (sd.title.trim().isEmpty) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final tok = MhTheme.colors(context);
    final isDesktop = MhTheme.of(context).isDesktop;
    final draft = _draft!;
    final user = state.user!;
    final isAdmin = user.role == 'admin';
    final isTree = isAdmin && draft.type == 'tree';
    final teamName = Seed.teams[draft.team]?.name ?? 'team';
    final submitEnabled = _canSubmit(draft, isTree);

    return ScreenFrame(
      headPad: true,
      slivers: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Kicker(isAdmin ? 'Create & assign' : 'Create for your team'),
            const SizedBox(height: 8),
            RichText(
              text: TextSpan(
                style: display(34, weight: 700, em: -.035, lh: 1.02, color: tok.text),
                children: [
                  const TextSpan(text: 'New task'),
                  TextSpan(text: '.', style: TextStyle(color: tok.accent)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isAdmin) ...[
                    _label(tok, 'Task type'),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _TypeCard(
                            selected: draft.type == 'normal',
                            icon: 'file',
                            title: 'Normal Task',
                            onTap: () => setState(() => draft.type = 'normal'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TypeCard(
                            selected: draft.type == 'tree',
                            icon: 'tasks',
                            title: 'Tree Task',
                            onTap: () => setState(() => draft.type = 'tree'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                  _label(tok, isTree ? 'Parent Task Title' : 'Task title'),
                  _field(
                    tok,
                    TextField(
                      controller: _title,
                      onChanged: (v) => setState(() => draft.title = v),
                      style: sans(13.5, color: tok.text),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: isTree
                            ? 'e.g. School Event'
                            : 'e.g. Awards night — stage and lighting test',
                        hintStyle: sans(13.5, color: tok.dim),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _label(tok, isTree ? 'Description' : 'Description / instructions'),
                  _field(
                    tok,
                    TextField(
                      controller: _desc,
                      onChanged: (v) => draft.desc = v,
                      maxLines: isDesktop ? 4 : 3,
                      style: sans(13, lh: 1.55, color: tok.text),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'What needs doing, sizes, locations, and what counts as finished',
                        hintStyle: sans(13, lh: 1.55, color: tok.dim),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _label(tok, isTree ? 'Overall Deadline' : 'Deadline'),
                  GestureDetector(
                    onTap: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.tryParse('${draft.due}T12:00:00') ?? now,
                        firstDate: DateTime(now.year, now.month, now.day),
                        lastDate: DateTime(now.year + 2),
                      );
                      if (picked == null) return;
                      final iso =
                          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                      setState(() => draft.due = iso);
                    },
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      decoration: BoxDecoration(
                        color: tok.dark ? const Color(0x08FFFFFF) : const Color(0x061A121E),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: tok.line),
                      ),
                      child: Row(
                        children: [
                          MhIcon('clock', size: 15, color: tok.muted),
                          const SizedBox(width: 9),
                          Text(
                            draft.due.isEmpty ? 'No deadline' : AppState.fmtDue(draft.due),
                            style: sans(12.5, color: draft.due.isEmpty ? tok.dim : tok.text),
                          ),
                          const Spacer(),
                          Text('Pick a date', style: sans(11, color: tok.dim)),
                        ],
                      ),
                    ),
                  ),
                  if (!isTree) ...[
                    const SizedBox(height: 18),
                    _label(tok, isAdmin ? 'Department' : 'Your department'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final k in ['design', 'photo', 'edit'])
                          if (isAdmin || k == user.team)
                            GestureDetector(
                              onTap: isAdmin ? () => setState(() => draft.team = k) : null,
                              child: Container(
                                height: 36,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  color: draft.team == k
                                      ? (tok.dark ? tok.text : const Color(0xFF17131A))
                                      : (tok.dark ? Colors.transparent : Colors.white),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: draft.team == k ? (tok.dark ? tok.text : const Color(0xFF17131A)) : tok.line,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(color: tok.team(k), shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      Seed.teams[k]!.name,
                                      style: sans(12, weight: 600, color: draft.team == k ? tok.bg : tok.muted),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (isTree) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    'SUBTASKS',
                    style: sans(11, weight: 700, em: .1, color: tok.text),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${draft.subtasks.length}',
                    style: sans(11, weight: 700, color: tok.dim),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _addSubtask(state),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: tok.dark ? const Color(0x0DFFFFFF) : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: tok.accent.withValues(alpha: .45)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MhIcon('plus', size: 12, color: tok.accent),
                          const SizedBox(width: 5),
                          Text(
                            '+ Add Subtask',
                            style: sans(11.5, weight: 600, color: tok.accent),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (draft.subtasks.isEmpty)
                _Card(
                  child: Row(
                    children: [
                      MhIcon('tasks', size: 16, color: tok.dim),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'No subtasks added yet. Click "+ Add Subtask" to assign deliverables to Team Leaders.',
                          style: sans(12.5, color: tok.muted),
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (var i = 0; i < draft.subtasks.length; i++) ...[
                  _SubtaskFormCard(
                    index: i,
                    subtask: draft.subtasks[i],
                    controllers: _subControllers[i],
                    deptOrder: _deptOrder,
                    deptLabel: _deptLabel,
                    leaders: state.leadersForTeam(draft.subtasks[i].team),
                    onDeptChanged: (dept) => _changeSubtaskDept(state, i, dept),
                    onLeaderChanged: (leaderId) => setState(() => draft.subtasks[i].leaderId = leaderId),
                    onDueChanged: (iso) => setState(() => draft.subtasks[i].due = iso),
                    onTitleChanged: (v) => setState(() => draft.subtasks[i].title = v),
                    onDescChanged: (v) => draft.subtasks[i].desc = v,
                    onRemove: () => _removeSubtask(i),
                  ),
                  if (i != draft.subtasks.length - 1) const SizedBox(height: 12),
                ],
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tok.dark ? const Color(0x0DFFFFFF) : const Color(0x0AFF5A2E),
                borderRadius: BorderRadius.circular(R.card),
                border: Border.all(color: tok.accent.withValues(alpha: .3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MhIcon('users', size: 16, color: tok.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isTree
                              ? 'Each subtask will be sent to its assigned Team Leader as "Assigned to Team Leader"'
                              : 'Goes to the $teamName open pool, unowned',
                          style: sans(12.5, weight: 600, color: tok.text),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (isDesktop)
              Row(
                children: [
                  SizedBox(width: 150, child: Btn(label: 'Cancel', block: true, onTap: state.closeCompose)),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 240,
                    child: Btn(
                      label: isTree ? 'Create Tree Task' : 'Create task',
                      icon: 'plus',
                      block: true,
                      kind: BtnKind.primary,
                      enabled: submitEnabled,
                      onTap: state.createTask,
                    ),
                  ),
                ],
              )
            else ...[
              Btn(
                label: isTree ? 'Create Tree Task' : 'Create task',
                icon: 'plus',
                block: true,
                kind: BtnKind.primary,
                enabled: submitEnabled,
                onTap: state.createTask,
              ),
              const SizedBox(height: 9),
              Btn(label: 'Cancel', block: true, onTap: state.closeCompose),
            ],
          ],
        ),
      ],
    );
  }

  Widget _label(Tok tok, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(text.toUpperCase(), style: sans(10.5, weight: 700, em: .1, color: tok.dim)),
      );

  Widget _field(Tok tok, Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: tok.dark ? const Color(0x08FFFFFF) : const Color(0x061A121E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tok.line),
        ),
        child: child,
      );
}

class _SubtaskFormCard extends StatelessWidget {
  const _SubtaskFormCard({
    required this.index,
    required this.subtask,
    required this.controllers,
    required this.deptOrder,
    required this.deptLabel,
    required this.leaders,
    required this.onDeptChanged,
    required this.onLeaderChanged,
    required this.onDueChanged,
    required this.onTitleChanged,
    required this.onDescChanged,
    required this.onRemove,
  });

  final int index;
  final SubtaskDraft subtask;
  final _SubtaskControllers controllers;
  final List<String> deptOrder;
  final String Function(String) deptLabel;
  final List<Person> leaders;
  final ValueChanged<String> onDeptChanged;
  final ValueChanged<String> onLeaderChanged;
  final ValueChanged<String> onDueChanged;
  final ValueChanged<String> onTitleChanged;
  final ValueChanged<String> onDescChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tok = MhTheme.colors(context);
    final selectedLeaderId = leaders.any((p) => p.id == subtask.leaderId)
        ? subtask.leaderId
        : (leaders.isNotEmpty ? leaders.first.id : null);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TeamTag(subtask.team, label: deptLabel(subtask.team)),
              const SizedBox(width: 8),
              Text(
                'Subtask ${index + 1}',
                style: sans(12.5, weight: 700, color: tok.text),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tok.dark ? const Color(0x08FFFFFF) : const Color(0x061A121E),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tok.line),
                  ),
                  child: MhIcon('x', size: 13, color: tok.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _subLabel(tok, 'Subtask Name'),
          _subField(
            tok,
            TextField(
              controller: controllers.title,
              onChanged: onTitleChanged,
              style: sans(13, color: tok.text),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'e.g. Photograph the school event',
                hintStyle: sans(13, color: tok.dim),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _subLabel(tok, 'Subtask Description'),
          _subField(
            tok,
            TextField(
              controller: controllers.desc,
              onChanged: onDescChanged,
              maxLines: 2,
              style: sans(12.5, lh: 1.5, color: tok.text),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Instructions and deliverables for this subtask',
                hintStyle: sans(12.5, lh: 1.5, color: tok.dim),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _subLabel(tok, 'Department'),
                    _dropdownBox<String>(
                      tok,
                      value: subtask.team,
                      items: [
                        for (final dept in deptOrder)
                          DropdownMenuItem(
                            value: dept,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: tok.team(dept),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    deptLabel(dept),
                                    overflow: TextOverflow.ellipsis,
                                    style: sans(12.5, weight: 600, color: tok.text),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) onDeptChanged(v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _subLabel(tok, 'Assign to Team Leader'),
                    _dropdownBox<String>(
                      tok,
                      value: selectedLeaderId,
                      hint: 'No leader found',
                      items: [
                        for (final lead in leaders)
                          DropdownMenuItem(
                            value: lead.id,
                            child: Text(
                              lead.name,
                              overflow: TextOverflow.ellipsis,
                              style: sans(12.5, weight: 600, color: tok.text),
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) onLeaderChanged(v);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _subLabel(tok, 'Deadline'),
          GestureDetector(
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.tryParse('${subtask.due}T12:00:00') ?? now,
                firstDate: DateTime(now.year, now.month, now.day),
                lastDate: DateTime(now.year + 2),
              );
              if (picked == null) return;
              final iso =
                  '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
              onDueChanged(iso);
            },
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: tok.dark ? const Color(0x08FFFFFF) : const Color(0x061A121E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tok.line),
              ),
              child: Row(
                children: [
                  MhIcon('clock', size: 14, color: tok.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      subtask.due.isEmpty ? 'No deadline' : AppState.fmtDue(subtask.due),
                      overflow: TextOverflow.ellipsis,
                      style: sans(12.5, color: subtask.due.isEmpty ? tok.dim : tok.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _subLabel(Tok tok, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text.toUpperCase(), style: sans(10, weight: 700, em: .09, color: tok.dim)),
      );

  Widget _subField(Tok tok, Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tok.dark ? const Color(0x08FFFFFF) : const Color(0x061A121E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tok.line),
        ),
        child: child,
      );

  Widget _dropdownBox<T>(
    Tok tok, {
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    String? hint,
  }) =>
      Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: tok.dark ? const Color(0x08FFFFFF) : const Color(0x061A121E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tok.line),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            dropdownColor: tok.dark ? const Color(0xFF1A1A20) : Colors.white,
            hint: hint != null ? Text(hint, style: sans(12, color: tok.dim)) : null,
            icon: MhIcon('arrowDown', size: 12, color: tok.muted),
            items: items,
            onChanged: onChanged,
          ),
        ),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tok = MhTheme.colors(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tok.dark ? const Color(0x0AFFFFFF) : Colors.white,
        borderRadius: BorderRadius.circular(R.card),
        border: Border.all(color: tok.dark ? const Color(0x14FFFFFF) : tok.line),
        boxShadow: tok.dark ? null : tok.shadow1,
      ),
      child: child,
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final bool selected;
  final String icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tok = MhTheme.colors(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? tok.accent.withValues(alpha: tok.dark ? .16 : .06)
              : (tok.dark ? const Color(0x0EFFFFFF) : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? tok.accent.withValues(alpha: .6) : tok.line2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tok.accent.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: MhIcon(icon, size: 14, color: tok.accent),
                ),
                const Spacer(),
                Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? tok.accent : Colors.transparent,
                    border: Border.all(color: selected ? tok.accent : tok.line2),
                  ),
                  child: selected ? const Center(child: MhIcon('check', size: 9, color: Colors.white)) : null,
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(title, style: sans(12.5, weight: 650, color: tok.text)),
          ],
        ),
      ),
    );
  }
}
