import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/providers/workforce_hr_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 4: Project & Sprint Workspace (Projects, Sprints, Kanban Board).
class ProjectsSprintsView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const ProjectsSprintsView({super.key, required this.isAdmin, this.officeId});

  @override
  State<ProjectsSprintsView> createState() => _ProjectsSprintsViewState();
}

class _ProjectsSprintsViewState extends State<ProjectsSprintsView> {
  String? _selectedProjectId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  String get _officeId =>
      widget.officeId ??
      context.read<OfficeProvider>().selectedOffice?.id ??
      'off-1';

  Future<void> _load() async {
    if (!mounted) return;
    final p = context.read<WorkforceHrProvider>();
    await p.loadProjects(officeId: widget.officeId);
    if (p.projects.isNotEmpty) {
      _selectedProjectId ??= '${p.projects.first['id']}';
      await p.loadProjectWorkspace(_selectedProjectId!);
    }
  }

  void _openCreateProjectDialog() {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final now = DateTime.now();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Project'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(labelText: 'Project Code (e.g. OMS-2026)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Project Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (codeCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) {
                return;
              }
              final p = context.read<WorkforceHrProvider>();
              final ok = await p.createProject({
                'officeId': _officeId,
                'code': codeCtrl.text.trim(),
                'name': nameCtrl.text.trim(),
                'description': descCtrl.text.trim(),
                'startDate': now.toIso8601String().substring(0, 10),
                'targetEndDate': now
                    .add(const Duration(days: 60))
                    .toIso8601String()
                    .substring(0, 10),
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Project created');
              if (ok) _load();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _openCreateSprintDialog() {
    if (_selectedProjectId == null) return;
    final nameCtrl = TextEditingController();
    final goalCtrl = TextEditingController();
    final now = DateTime.now();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Sprint'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Sprint Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: goalCtrl,
                decoration: const InputDecoration(labelText: 'Sprint Goal'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final p = context.read<WorkforceHrProvider>();
              final ok = await p.createSprint(_selectedProjectId!, {
                'name': nameCtrl.text.trim(),
                'goal': goalCtrl.text.trim(),
                'startDate': now.toIso8601String().substring(0, 10),
                'endDate': now
                    .add(const Duration(days: 14))
                    .toIso8601String()
                    .substring(0, 10),
              });
              if (!mounted) return;
              Navigator.pop(ctx);
              _toast(ok, p.lastError ?? 'Sprint created');
              if (ok) p.loadProjectWorkspace(_selectedProjectId!);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _openCreateTaskDialog() {
    if (_selectedProjectId == null) return;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String priority = 'Medium';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add Project Task'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Task Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(value: 'Low', child: Text('Low')),
                    DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'High', child: Text('High')),
                    DropdownMenuItem(value: 'Critical', child: Text('Critical')),
                  ],
                  onChanged: (v) => setS(() => priority = v ?? 'Medium'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final p = context.read<WorkforceHrProvider>();
                final ok = await p.createProjectTask(_selectedProjectId!, {
                  if (p.sprints.isNotEmpty) 'sprintId': p.sprints.first['id'],
                  'title': titleCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'priority': priority,
                  'storyPoints': 3,
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                _toast(ok, p.lastError ?? 'Task added');
                if (ok) {
                  await p.loadProjectWorkspace(_selectedProjectId!);
                  await p.loadProjects(officeId: widget.officeId);
                }
              },
              child: const Text('Add Task'),
            ),
          ],
        ),
      ),
    );
  }

  void _toast(bool ok, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: ok ? AppColors.successGreen : AppColors.dangerRed,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<WorkforceHrProvider>();
    final todo = p.projectTasks
        .where((t) => '${t['status']}'.toLowerCase() == 'todo')
        .toList();
    final inProgress = p.projectTasks
        .where((t) =>
            '${t['status']}'.toLowerCase() == 'in progress' ||
            '${t['status']}'.toLowerCase() == 'in_progress')
        .toList();
    final done = p.projectTasks
        .where((t) => '${t['status']}'.toLowerCase() == 'done')
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Projects & Sprint Planning',
          subtitle: 'Manage projects, sprints, backlog & progress tracking',
          trailing: Wrap(
            spacing: 8,
            children: [
              if (widget.isAdmin)
                CustomButton(
                  label: 'New Project',
                  icon: Icons.add,
                  onPressed: _openCreateProjectDialog,
                ),
              if (_selectedProjectId != null && widget.isAdmin)
                CustomButton(
                  label: 'New Sprint',
                  icon: Icons.speed_rounded,
                  onPressed: _openCreateSprintDialog,
                ),
              if (_selectedProjectId != null)
                CustomButton(
                  label: 'Add Task',
                  icon: Icons.add_task_rounded,
                  onPressed: _openCreateTaskDialog,
                ),
            ],
          ),
          child: p.projects.isEmpty
              ? const Text('No projects found. Create a project to begin.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: p.projects.map((proj) {
                        final id = '${proj['id']}';
                        final selected = id == _selectedProjectId;
                        return ChoiceChip(
                          label: Text(
                              '${proj['code']} • ${proj['name']} (${proj['progress_percent'] ?? 0}%)'),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _selectedProjectId = id);
                            p.loadProjectWorkspace(id);
                          },
                        );
                      }).toList(),
                    ),
                    if (p.sprints.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Sprints: ${p.sprints.map((s) => '${s['name']} (${s['status']})').join('  •  ')}',
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 16),
        if (_selectedProjectId != null)
          LayoutBuilder(
            builder: (ctx, c) {
              final wide = c.maxWidth >= 820;
              final cols = [
                _kanbanColumn('Todo', todo, 'In Progress', p),
                _kanbanColumn('In Progress', inProgress, 'Done', p),
                _kanbanColumn('Done', done, 'Todo', p),
              ];
              return wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: cols
                          .map((w) => Expanded(
                                  child: Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: w,
                              )))
                          .toList(),
                    )
                  : Column(
                      children: cols
                          .map((w) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: w,
                              ))
                          .toList(),
                    );
            },
          ),
      ],
    );
  }

  Widget _kanbanColumn(String title, List<Map<String, dynamic>> tasks,
      String nextStatus, WorkforceHrProvider p) {
    return EnterpriseCard(
      title: '$title (${tasks.length})',
      child: tasks.isEmpty
          ? const Text('No tasks')
          : Column(
              children: tasks.map((t) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${t['title']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          StatusChip(label: '${t['priority'] ?? 'Medium'}'),
                          TextButton(
                            onPressed: () async {
                              final ok = await p.updateProjectTaskStatus(
                                  '${t['id']}', nextStatus);
                              if (ok && _selectedProjectId != null) {
                                await p.loadProjectWorkspace(_selectedProjectId!);
                                await p.loadProjects(officeId: widget.officeId);
                              }
                            },
                            child: Text('Move to $nextStatus'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }
}
