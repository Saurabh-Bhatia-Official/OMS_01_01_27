import 'package:flutter/material.dart';
import 'package:oms_frontend/core/constants/app_colors.dart';
import 'package:oms_frontend/providers/enterprise_provider.dart';
import 'package:oms_frontend/providers/office_provider.dart';
import 'package:oms_frontend/screens/enterprise/enterprise_widgets.dart';
import 'package:oms_frontend/widgets/confirm_dialog.dart';
import 'package:oms_frontend/widgets/custom_button.dart';
import 'package:provider/provider.dart';

/// Module 1: Geo-Fenced & Biometric Attendance UI.
class GeoBiometricView extends StatefulWidget {
  final bool isAdmin;
  final String? officeId;

  const GeoBiometricView({super.key, required this.isAdmin, this.officeId});

  @override
  State<GeoBiometricView> createState() => _GeoBiometricViewState();
}

class _GeoBiometricViewState extends State<GeoBiometricView> {
  final _latCtrl = TextEditingController(text: '12.9716');
  final _lngCtrl = TextEditingController(text: '77.5946');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  String get _officeId =>
      widget.officeId ??
      context.read<OfficeProvider>().selectedOffice?.id ??
      'off-1';

  Future<void> _load() async {
    if (!mounted) return;
    await context.read<EnterpriseProvider>().loadGeoBiometricModule(
          officeId: widget.officeId,
          isAdmin: widget.isAdmin,
        );
  }

  void _openCreateGeofenceDialog() {
    final nameCtrl = TextEditingController();
    final latCtrl = TextEditingController(text: '12.9716');
    final lngCtrl = TextEditingController(text: '77.5946');
    final radCtrl = TextEditingController(text: '150');
    bool enforced = true;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add Office Geofence'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Zone Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: latCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Latitude'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: lngCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Longitude'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: radCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Radius (meters)'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enforce Geofence on Check-In/Out'),
                  value: enforced,
                  onChanged: (v) => setS(() => enforced = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final lat = double.tryParse(latCtrl.text.trim());
                final lng = double.tryParse(lngCtrl.text.trim());
                final rad = int.tryParse(radCtrl.text.trim()) ?? 150;
                if (nameCtrl.text.trim().isEmpty || lat == null || lng == null) {
                  return;
                }
                final ent = context.read<EnterpriseProvider>();
                final ok = await ent.createGeofence(
                  officeId: _officeId,
                  name: nameCtrl.text.trim(),
                  latitude: lat,
                  longitude: lng,
                  radiusMeters: rad,
                  enforced: enforced,
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (!mounted) return;
                showEntSnack(context, ok, 'Geofence created', ent.lastError);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      latCtrl.dispose();
      lngCtrl.dispose();
      radCtrl.dispose();
    });
  }

  void _openRegisterDeviceDialog() {
    final nameCtrl = TextEditingController();
    final serialCtrl = TextEditingController();
    final vendorCtrl = TextEditingController(text: 'ZKTeco');
    final urlCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Register Biometric Device'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Device Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: serialCtrl,
                decoration: const InputDecoration(labelText: 'Serial Number'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: vendorCtrl,
                decoration: const InputDecoration(labelText: 'Vendor (ZKTeco/eSSL/Hikvision)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(labelText: 'Device Endpoint URL (Optional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty || serialCtrl.text.trim().isEmpty) return;
              final ent = context.read<EnterpriseProvider>();
              final ok = await ent.registerBiometricDevice(
                officeId: _officeId,
                deviceName: nameCtrl.text.trim(),
                serialNumber: serialCtrl.text.trim(),
                vendor: vendorCtrl.text.trim(),
                endpointUrl: urlCtrl.text.trim(),
              );
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              showEntSnack(context, ok, 'Biometric device registered', ent.lastError);
            },
            child: const Text('Register'),
          ),
        ],
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      serialCtrl.dispose();
      vendorCtrl.dispose();
      urlCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ent = context.watch<EnterpriseProvider>();
    final report = ent.geoAttendanceReport;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExternalConfigBanner(
          message:
              'GPS geofence verification and attendance tracking are fully live against PostgreSQL. '
              'Hardware biometric sync is marked PENDING EXTERNAL CONFIGURATION until vendor device credentials/endpoints are attached.',
        ),
        if (ent.isLoading) const LinearProgressIndicator(),
        const SizedBox(height: 8),
        EnterpriseCard(
          title: 'GPS Attendance Check-In / Check-Out',
          subtitle: 'Verify coordinates against configured office geofence before punching',
          trailing: CustomButton(
            label: 'Refresh',
            icon: Icons.refresh_rounded,
            variant: CustomButtonVariant.outlined,
            onPressed: _load,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: 170,
                    child: TextField(
                      controller: _latCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Latitude'),
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: TextField(
                      controller: _lngCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Longitude'),
                    ),
                  ),
                  CustomButton(
                    label: 'Verify Location',
                    icon: Icons.my_location_rounded,
                    variant: CustomButtonVariant.outlined,
                    onPressed: () async {
                      final lat = double.tryParse(_latCtrl.text.trim());
                      final lng = double.tryParse(_lngCtrl.text.trim());
                      if (lat == null || lng == null) return;
                      final ok = await ent.verifyLocation(_officeId, lat, lng);
                      if (!context.mounted) return;
                      showEntSnack(
                        context,
                        ok,
                        'Within fence: ${ent.lastGeoVerify?['withinGeofence']} (${ent.lastGeoVerify?['nearestDistanceMeters']}m)',
                        ent.lastError,
                      );
                    },
                  ),
                  CustomButton(
                    label: 'Geo Check-In',
                    icon: Icons.login_rounded,
                    onPressed: () async {
                      final lat = double.tryParse(_latCtrl.text.trim());
                      final lng = double.tryParse(_lngCtrl.text.trim());
                      if (lat == null || lng == null) return;
                      final ok = await ent.geoCheckIn(_officeId, lat, lng);
                      if (!context.mounted) return;
                      showEntSnack(context, ok, 'Geo-fenced check-in recorded', ent.lastError);
                      if (ok) _load();
                    },
                  ),
                  CustomButton(
                    label: 'Geo Check-Out',
                    icon: Icons.logout_rounded,
                    variant: CustomButtonVariant.success,
                    onPressed: () async {
                      final lat = double.tryParse(_latCtrl.text.trim());
                      final lng = double.tryParse(_lngCtrl.text.trim());
                      if (lat == null || lng == null) return;
                      final ok = await ent.geoCheckOut(_officeId, lat, lng);
                      if (!context.mounted) return;
                      showEntSnack(context, ok, 'Geo-fenced check-out recorded', ent.lastError);
                      if (ok) _load();
                    },
                  ),
                ],
              ),
              if (ent.lastGeoVerify != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Last check: ${ent.lastGeoVerify!['withinGeofence'] == true ? 'Inside' : 'Outside'} geofence • '
                  'Nearest distance: ${ent.lastGeoVerify!['nearestDistanceMeters']}m',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: ent.lastGeoVerify!['withinGeofence'] == true
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        EnterpriseCard(
          title: 'Office Geofence Zones (${ent.geofences.length})',
          trailing: widget.isAdmin
              ? CustomButton(
                  label: 'Add Geofence',
                  icon: Icons.add_location_alt_rounded,
                  onPressed: _openCreateGeofenceDialog,
                )
              : null,
          child: ent.geofences.isEmpty
              ? const Text('No geofence zones configured yet.',
                  style: TextStyle(color: AppColors.textSecondary))
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ent.geofences.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final g = ent.geofences[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.location_on_outlined, color: AppColors.primaryBlue),
                      title: Text('${g['name']} (${g['radiusMeters']}m)',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Lat: ${g['latitude']}, Lng: ${g['longitude']}'),
                      trailing: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(label: g['enforced'] == true ? 'Enforced' : 'Advisory'),
                          if (widget.isAdmin)
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppColors.dangerRed),
                              onPressed: () async {
                                final yes = await showConfirmDialog(
                                  context,
                                  title: 'Delete Geofence',
                                  message: 'Remove geofence "${g['name']}"?',
                                  confirmLabel: 'Delete',
                                );
                                if (!yes || !context.mounted) return;
                                final ok = await ent.deleteGeofence('${g['id']}', officeId: widget.officeId);
                                if (!context.mounted) return;
                                showEntSnack(context, ok, 'Geofence deleted', ent.lastError);
                              },
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        if (widget.isAdmin) ...[
          const SizedBox(height: 16),
          EnterpriseCard(
            title: 'Biometric Devices (${ent.biometricDevices.length})',
            subtitle: 'Hardware registration & vendor sync status',
            trailing: CustomButton(
              label: 'Register Device',
              icon: Icons.fingerprint_rounded,
              onPressed: _openRegisterDeviceDialog,
            ),
            child: ent.biometricDevices.isEmpty
                ? const Text('No biometric devices registered.',
                    style: TextStyle(color: AppColors.textSecondary))
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: ent.biometricDevices.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final d = ent.biometricDevices[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.devices_rounded, color: AppColors.darkBlue),
                        title: Text('${d['deviceName']} (${d['vendor']})',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('Serial: ${d['serialNumber']}'),
                        trailing: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            StatusChip(label: '${d['status']}'),
                            OutlinedButton(
                              onPressed: () async {
                                final res = await ent.syncBiometricDevice('${d['id']}');
                                if (!context.mounted) return;
                                showEntSnack(
                                  context,
                                  res != null,
                                  '${res?['message'] ?? 'Sync checked'}',
                                  ent.lastError,
                                );
                              },
                              child: const Text('Sync'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 16),
          EnterpriseCard(
            title: '30-Day Geo & Punctuality Attendance Report',
            child: report == null
                ? const Text('No report data loaded yet.',
                    style: TextStyle(color: AppColors.textSecondary))
                : Wrap(
                    spacing: 18,
                    runSpacing: 12,
                    children: [
                      _stat('Total Records', '${report['totalRecords']}'),
                      _stat('Geo Check-Ins', '${report['geofenceCheckIns']}'),
                      _stat('Late Arrivals', '${report['lateArrivals']}'),
                      _stat('Early Departures', '${report['earlyDepartures']}'),
                      _stat('Outside Fence', '${report['outsideGeofenceCount']}'),
                      _stat('Biometric Devices', '${report['biometricDevices']}'),
                    ],
                  ),
          ),
        ],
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
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.darkBlue)),
          Text(label,
              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
