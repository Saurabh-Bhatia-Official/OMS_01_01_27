import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/finance_ops_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 12: Internal Helpdesk & IT Ticketing UI.
class HelpdeskView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const HelpdeskView({super.key, required this.isAdmin, this.officeId});

  @override
  State<HelpdeskView> createState() => _HelpdeskViewState();
}

class _HelpdeskViewState extends State<HelpdeskView> {
  String? _selectedTicketId;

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
    await context
        .read<FinanceOpsProvider>()
        .loadHelpdesk(officeId: widget.officeId);
  }

  void _openCreateTicketDialog() {
    final subjCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'IT Support';
    String priority = 'Medium';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Raise Helpdesk Ticket'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(
                        value: 'IT Support', child: Text('IT Support')),
                    DropdownMenuItem(
                        value: 'Hardware', child: Text('Hardware')),
                    DropdownMenuItem(value: 'HR', child: Text('HR')),
                    DropdownMenuItem(
                        value: 'Facilities', child: Text('Facilities')),
                  ],
                  onChanged: (v) => setS(() => category = v ?? 'IT Support'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(value: 'Low', child: Text('Low')),
                    DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'High', child: Text('High')),
                    DropdownMenuItem(value: 'Urgent', child: Text('Urgent')),
                  ],
                  onChanged: (v) => setS(() => priority = v ?? 'Medium'),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: subjCtrl,
                    decoration: const InputDecoration(labelText: 'Subject')),
                const SizedBox(height: 10),
                TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Description')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (subjCtrl.text.trim().isEmpty ||
                    descCtrl.text.trim().isEmpty) {
                  return;
                }
                final p = context.read<FinanceOpsProvider>();
                final ok = await p.createTicket({
                  'officeId': _officeId,
                  'category': category,
                  'priority': priority,
                  'subject': subjCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                });
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(
                      ok ? 'Ticket created' : (p.lastError ?? 'Failed')),
                  backgroundColor:
                      ok ? AppColors.successGreen : AppColors.dangerRed,
                ));
                if (ok) _load();
              },
              child: const Text('Submit Ticket'),
            ),
          ],
        ),
      ),
    );
  }

  void _openCommentsDialog(String ticketId, String subject) {
    final commentCtrl = TextEditingController();
    final p = context.read<FinanceOpsProvider>();
    p.loadTicketComments(ticketId);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Comments: $subject'),
        content: SizedBox(
          width: 440,
          child: Consumer<FinanceOpsProvider>(
            builder: (ctx, fp, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (fp.ticketComments.isEmpty)
                  const Text('No comments yet.')
                else
                  ...fp.ticketComments.map((c) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text('${c['author_username'] ?? 'User'}'),
                        subtitle: Text('${c['body']}'),
                      )),
                const SizedBox(height: 10),
                TextField(
                  controller: commentCtrl,
                  decoration: const InputDecoration(labelText: 'Add a comment'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton(
            onPressed: () async {
              if (commentCtrl.text.trim().isEmpty) return;
              if (await p.addTicketComment(
                  ticketId, commentCtrl.text.trim(), false)) {
                commentCtrl.clear();
                p.loadTicketComments(ticketId);
              }
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FinanceOpsProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.isLoading) const LinearProgressIndicator(),
        EnterpriseCard(
          title: 'Internal Helpdesk & IT Ticketing',
          subtitle: 'SLA tracking, ticket triage, comments & resolution',
          trailing: CustomButton(
            label: 'New Ticket',
            icon: Icons.support_agent_outlined,
            onPressed: _openCreateTicketDialog,
          ),
          child: p.tickets.isEmpty
              ? const Text('No helpdesk tickets found.')
              : Column(
                  children: p.tickets.map((t) {
                    final id = '${t['id']}';
                    final status = '${t['status']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          '${t['ticket_number'] ?? id} • ${t['subject']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${t['category']} • Priority: ${t['priority']} • ${t['description']}'),
                      trailing: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: status),
                          IconButton(
                            tooltip: 'Comments',
                            icon: const Icon(Icons.comment_outlined),
                            onPressed: () {
                              _selectedTicketId = id;
                              _openCommentsDialog(
                                  _selectedTicketId!, '${t['subject']}');
                            },
                          ),
                          if (widget.isAdmin && status != 'Resolved')
                            OutlinedButton(
                              onPressed: () async {
                                if (await p.updateTicket(id, {
                                  'status': 'Resolved',
                                  'resolutionNotes': 'Resolved by IT Support',
                                })) {
                                  _load();
                                }
                              },
                              child: const Text('Resolve'),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}
