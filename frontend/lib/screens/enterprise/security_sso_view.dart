import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 5: Enterprise Security & SSO Controls UI.
class SecuritySsoView extends StatefulWidget {
  const SecuritySsoView({super.key});

  @override
  State<SecuritySsoView> createState() => _SecuritySsoViewState();
}

class _SecuritySsoViewState extends State<SecuritySsoView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EnterpriseProvider>().loadSecurityModule();
    });
  }

  void _openPolicyDialog() {
    final p = context.read<EnterpriseProvider>().securityPolicy ?? {};
    final minLenCtrl = TextEditingController(text: '${p['min_password_length'] ?? 8}');
    final expiryCtrl = TextEditingController(text: '${p['password_expiry_days'] ?? 90}');
    final maxAttCtrl = TextEditingController(text: '${p['max_login_attempts'] ?? 5}');
    final lockoutCtrl = TextEditingController(text: '${p['lockout_minutes'] ?? 15}');
    final timeoutCtrl = TextEditingController(text: '${p['session_timeout_minutes'] ?? 1440}');
    final ipCtrl = TextEditingController(text: '${p['ip_allowlist'] ?? ''}');
    bool reqSpecial = p['require_special_char'] != false;
    bool mfaReq = p['mfa_required'] == true;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Update Enterprise Security Policy'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: minLenCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Minimum Password Length'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: expiryCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Password Expiry (Days)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: maxAttCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max Failed Login Attempts'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: lockoutCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Lockout Duration (Minutes)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: timeoutCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Session Timeout (Minutes)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: ipCtrl,
                    decoration: const InputDecoration(labelText: 'IP Allowlist (CSV, optional)'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Require Special Character in Password'),
                    value: reqSpecial,
                    onChanged: (v) => setS(() => reqSpecial = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Require MFA for Privileged Accounts'),
                    value: mfaReq,
                    onChanged: (v) => setS(() => mfaReq = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final ent = context.read<EnterpriseProvider>();
                final ok = await ent.saveSecurityPolicy({
                  'minPasswordLength': int.tryParse(minLenCtrl.text.trim()) ?? 8,
                  'requireSpecialChar': reqSpecial,
                  'passwordExpiryDays': int.tryParse(expiryCtrl.text.trim()) ?? 90,
                  'maxLoginAttempts': int.tryParse(maxAttCtrl.text.trim()) ?? 5,
                  'lockoutMinutes': int.tryParse(lockoutCtrl.text.trim()) ?? 15,
                  'sessionTimeoutMinutes': int.tryParse(timeoutCtrl.text.trim()) ?? 1440,
                  'mfaRequired': mfaReq,
                  'ipAllowlist': ipCtrl.text.trim(),
                });
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                showEntSnack(context, ok, 'Security policy saved', ent.lastError);
              },
              child: const Text('Save Policy'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      minLenCtrl.dispose();
      expiryCtrl.dispose();
      maxAttCtrl.dispose();
      lockoutCtrl.dispose();
      timeoutCtrl.dispose();
      ipCtrl.dispose();
    });
  }

  void _openAddSsoDialog() {
    final nameCtrl = TextEditingController();
    final issuerCtrl = TextEditingController();
    final clientCtrl = TextEditingController();
    final cbCtrl = TextEditingController();
    final domainCtrl = TextEditingController();
    String type = 'OIDC';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Configure SSO Provider'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Provider Name')),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    decoration: const InputDecoration(labelText: 'Protocol'),
                    items: const [
                      DropdownMenuItem(value: 'OIDC', child: Text('OAuth 2.0 / OpenID Connect')),
                      DropdownMenuItem(value: 'SAML2', child: Text('SAML 2.0')),
                    ],
                    onChanged: (v) { if (v != null) setS(() => type = v); },
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: issuerCtrl, decoration: const InputDecoration(labelText: 'Issuer / Metadata URL')),
                  const SizedBox(height: 8),
                  TextField(controller: clientCtrl, decoration: const InputDecoration(labelText: 'Client ID / Entity ID')),
                  const SizedBox(height: 8),
                  TextField(controller: cbCtrl, decoration: const InputDecoration(labelText: 'Callback / ACS URL')),
                  const SizedBox(height: 8),
                  TextField(controller: domainCtrl, decoration: const InputDecoration(labelText: 'Allowed Domain (optional)')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final ent = context.read<EnterpriseProvider>();
                final ok = await ent.createSsoProvider({
                  'name': nameCtrl.text.trim(),
                  'providerType': type,
                  'issuerUrl': issuerCtrl.text.trim(),
                  'clientId': clientCtrl.text.trim(),
                  'callbackUrl': cbCtrl.text.trim(),
                  'domainRestriction': domainCtrl.text.trim(),
                  'enabled': false,
                });
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                showEntSnack(context, ok, 'SSO provider saved (pending IdP credentials)', ent.lastError);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      issuerCtrl.dispose();
      clientCtrl.dispose();
      cbCtrl.dispose();
      domainCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ent = context.watch<EnterpriseProvider>();
    final ov = ent.securityOverview;
    final pol = ent.securityPolicy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExternalConfigBanner(
          message:
              'Security policies, JWT session management, login attempts & audit logs are fully active against PostgreSQL. '
              'Live OAuth 2.0/OIDC and SAML 2.0 SSO login is PENDING EXTERNAL CONFIGURATION until IdP credentials are supplied.',
        ),
        if (ent.isLoading) const LinearProgressIndicator(),
        const SizedBox(height: 8),
        EnterpriseCard(
          title: 'Security Posture Overview',
          trailing: Wrap(
            spacing: 8,
            children: [
              CustomButton(
                label: 'Refresh',
                icon: Icons.refresh_rounded,
                variant: CustomButtonVariant.outlined,
                onPressed: () => ent.loadSecurityModule(),
              ),
              CustomButton(
                label: 'Edit Policy',
                icon: Icons.shield_outlined,
                onPressed: _openPolicyDialog,
              ),
            ],
          ),
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              _stat('Min Password', '${pol?['min_password_length'] ?? 8} chars'),
              _stat('Max Attempts', '${pol?['max_login_attempts'] ?? 5}'),
              _stat('MFA Required', pol?['mfa_required'] == true ? 'Yes' : 'No'),
              _stat('SSO Providers', '${ov?['ssoProviderCount'] ?? ent.ssoProviders.length}'),
              _stat('Active Sessions', '${ov?['activeSessions'] ?? ent.userSessions.length}'),
              _stat('Failed Logins', '${ov?['failedLogins'] ?? 0}'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'SSO Identity Providers (${ent.ssoProviders.length})',
          trailing: CustomButton(
            label: 'Add Provider',
            icon: Icons.add_moderator_outlined,
            onPressed: _openAddSsoDialog,
          ),
          child: ent.ssoProviders.isEmpty
              ? const Text('No SSO providers configured yet.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.ssoProviders.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final s = ent.ssoProviders[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${s['name']} (${s['provider_type']})',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Issuer: ${s['issuer_url'] ?? 'Not set'} • Domain: ${s['domain_restriction'] ?? 'Any'}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: '${s['status']}'),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.dangerRed),
                            onPressed: () async {
                              final ok = await ent.deleteSsoProvider('${s['id']}');
                              if (!context.mounted) return;
                              showEntSnack(context, ok, 'SSO provider deleted', ent.lastError);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Active & Recent User Sessions (${ent.userSessions.length})',
          child: ent.userSessions.isEmpty
              ? const Text('No tracked sessions recorded yet.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.userSessions.take(15).length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final s = ent.userSessions[i];
                    final isActive = '${s['status']}' == 'ACTIVE';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('User: ${s['user_id']} • ${s['device_info'] ?? 'Unknown device'}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('IP: ${s['ip_address'] ?? '-'} • Last active: ${s['last_active_at'] ?? ''}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: '${s['status']}'),
                          if (isActive)
                            OutlinedButton(
                              onPressed: () async {
                                final yes = await showConfirmDialog(
                                  context,
                                  title: 'Revoke Session',
                                  message: 'Immediately revoke this user session?',
                                  confirmLabel: 'Revoke',
                                );
                                if (!yes || !context.mounted) return;
                                final ok = await ent.revokeSession('${s['id']}');
                                if (!context.mounted) return;
                                showEntSnack(context, ok, 'Session revoked', ent.lastError);
                              },
                              child: const Text('Revoke'),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Security Audit Logs (${ent.auditLogs.length})',
          child: ent.auditLogs.isEmpty
              ? const Text('No security audit events recorded yet.', style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.auditLogs.take(20).length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final a = ent.auditLogs[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('[${a['moduleName']}] ${a['action']} — ${a['summary']}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text('Actor: ${a['actorUsername']} • ${a['createdAt'] ?? ''}'),
                      trailing: StatusChip(label: '${a['severity']}'),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _stat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.darkBlue)),
          Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
