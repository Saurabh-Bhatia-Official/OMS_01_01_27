import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/core/utils/file_pick_helper.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 2: Document Versioning & E-Signatures UI.
class DocVersioningEsignView extends StatefulWidget {
  final String? officeId;

  const DocVersioningEsignView({super.key, this.officeId});

  @override
  State<DocVersioningEsignView> createState() => _DocVersioningEsignViewState();
}

class _DocVersioningEsignViewState extends State<DocVersioningEsignView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EnterpriseProvider>().loadDocumentsAndSignatures();
    });
  }

  Future<void> _uploadNewDoc() async {
    final picked = await pickSingleFilePayload(isImage: false);
    if (picked == null || !mounted) return;
    final ent = context.read<EnterpriseProvider>();
    final ok = await ent.uploadNewDocument(picked.bytes, picked.name);
    if (!mounted) return;
    showEntSnack(context, ok, 'Document uploaded to Cloudinary', ent.lastError);
  }

  Future<void> _uploadVersion(String mediaFileId) async {
    final summaryCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Upload New Document Version'),
        content: TextField(
          controller: summaryCtrl,
          decoration: const InputDecoration(labelText: 'Revision / Change Summary'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Pick File')),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      summaryCtrl.dispose();
      return;
    }
    final picked = await pickSingleFilePayload(isImage: false);
    final summary = summaryCtrl.text.trim().isEmpty ? 'Updated revision' : summaryCtrl.text.trim();
    summaryCtrl.dispose();
    if (picked == null || !mounted) return;
    final ent = context.read<EnterpriseProvider>();
    final ok = await ent.uploadNewVersion(mediaFileId, picked.bytes, picked.name, summary);
    if (!mounted) return;
    showEntSnack(context, ok, 'New version uploaded', ent.lastError);
  }

  void _openSignatureDialog(String mediaFileId, String fileName) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    String provider = 'INTERNAL';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Request E-Signature — $fileName'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Signer Name')),
                const SizedBox(height: 10),
                TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Signer Email')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: provider,
                  decoration: const InputDecoration(labelText: 'Signature Provider'),
                  items: const [
                    DropdownMenuItem(value: 'INTERNAL', child: Text('Internal Workflow')),
                    DropdownMenuItem(value: 'DOCUSIGN', child: Text('DocuSign (External)')),
                    DropdownMenuItem(value: 'ADOBE_SIGN', child: Text('Adobe Sign (External)')),
                    DropdownMenuItem(value: 'ZOHO_SIGN', child: Text('Zoho Sign (External)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => provider = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: msgCtrl, decoration: const InputDecoration(labelText: 'Message (Optional)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty) return;
                final ent = context.read<EnterpriseProvider>();
                final ok = await ent.requestSignature(
                  mediaFileId: mediaFileId,
                  officeId: widget.officeId,
                  signerName: nameCtrl.text.trim(),
                  signerEmail: emailCtrl.text.trim(),
                  provider: provider,
                  message: msgCtrl.text.trim(),
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                showEntSnack(context, ok, 'Signature request created', ent.lastError);
              },
              child: const Text('Send Request'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      emailCtrl.dispose();
      msgCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ent = context.watch<EnterpriseProvider>();
    final details = ent.selectedDocDetails;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExternalConfigBanner(
          message:
              'Cloudinary document versioning & audit logging are live. External legally binding e-signature providers '
              '(DocuSign/Adobe Sign/Zoho Sign) are PENDING EXTERNAL CONFIGURATION — internal requests are tracked strictly as workflow approvals.',
        ),
        if (ent.isLoading) const LinearProgressIndicator(),
        const SizedBox(height: 8),
        EnterpriseCard(
          title: 'Documents & Version Control (${ent.documents.length})',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Refresh',
                icon: Icons.refresh_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () => ent.loadDocumentsAndSignatures(),
              ),
              CustomButton(
                label: 'Upload Document',
                icon: Icons.upload_file_rounded,
                onPressed: _uploadNewDoc,
              ),
            ],
          ),
          child: ent.documents.isEmpty
              ? const Text('No documents found in repository.',
                  style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.documents.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final d = ent.documents[i];
                    final id = '${d['id']}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.description_outlined, color: AppColors.primaryBlue),
                      title: Text('${d['fileName']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${d['fileType']} • ${d['folder'] ?? 'general'} • ${d['uploadedBy'] ?? ''}'),
                      trailing: Wrap(
                        spacing: 6,
                        children: [
                          OutlinedButton(
                            onPressed: () => ent.loadDocumentDetails(id),
                            child: const Text('History'),
                          ),
                          OutlinedButton(
                            onPressed: () => _uploadVersion(id),
                            child: const Text('New Ver'),
                          ),
                          ElevatedButton(
                            onPressed: () => _openSignatureDialog(id, '${d['fileName']}'),
                            child: const Text('E-Sign'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        if (details != null) ...[
          const SizedBox(height: 16),
          EnterpriseCard(
            title: 'Selected Document: ${details['file_name']} (v${details['version_number'] ?? 1})',
            subtitle: 'Preview URL: ${details['secure_url'] ?? ''}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Revision History', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                for (final v in (details['versions'] as List? ?? const []))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• v${v['version_number']} — ${v['file_name']} (${v['change_summary'] ?? 'No note'}) by ${v['uploaded_by']}'),
                  ),
                const Divider(height: 20),
                const Text('Activity Audit Trail', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                for (final a in (details['auditLogs'] as List? ?? const []).take(10))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• [${a['action']}] ${a['summary']} (${a['actor_username']})',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'E-Signature Requests (${ent.signatureRequests.length})',
          child: ent.signatureRequests.isEmpty
              ? const Text('No signature requests submitted yet.',
                  style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.signatureRequests.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final s = ent.signatureRequests[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${s['signer_name']} (${s['signer_email']})',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Provider: ${s['provider']} • Doc: ${s['media_file_id']}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: '${s['status']}'),
                          if ('${s['status']}' == 'PENDING')
                            OutlinedButton(
                              onPressed: () async {
                                final ok = await ent.updateSignatureStatus('${s['id']}', 'SIGNED');
                                if (!context.mounted) return;
                                showEntSnack(context, ok, 'Marked as Signed (Internal)', ent.lastError);
                              },
                              child: const Text('Approve'),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
