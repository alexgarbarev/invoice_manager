import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:invoice_manager/repositories/app_repository.dart';
import 'package:provider/provider.dart';

import '../services/backup_service.dart';
import '../services/native_actions_service.dart';
import 'companies_management_modal.dart';
import 'contract_management_modal.dart';
import 'contractors_management_modal.dart';
import 'email_template_modal.dart';
import 'general_settings_modal.dart';

class SettingsModal extends StatefulWidget {
  const SettingsModal({super.key});

  @override
  State<SettingsModal> createState() => _SettingsModalState();
}

class _SettingsModalState extends State<SettingsModal> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: kIsWeb ? 4 : 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 30),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 900,
          height: 600,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  spacing: 8,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: TabBar(
                        controller: _tabController,
                        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                        tabs: [
                          Tab(text: 'Backup & Restore'),
                          Tab(text: 'Contractors'),
                          Tab(text: 'Contracts'),
                          Tab(text: 'Companies'),
                          if (!kIsWeb) const Tab(text: 'General'),
                          if (!kIsWeb) const Tab(text: 'Email Template'),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Divider(height: 1),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    Builder(
                      builder: (context) => Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.backup, size: 64, color: Colors.grey),
                            const SizedBox(height: 16),
                            const Text(
                              'Backup & Restore',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Export or import your data as ZIP archive',
                              style: TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    final backupService = BackupService(
                                      context.read<AppRepository>().database,
                                    );
                                    final zipData = await backupService.exportToZip();
                                    final timestamp = DateTime.now().millisecondsSinceEpoch;
                                    String? savedTo;
                                    if (kIsWeb) {
                                      await FileSaver.instance.saveFile(
                                        name: 'invoice_manager_backup_$timestamp',
                                        bytes: zipData,
                                        mimeType: MimeType.zip,
                                      );
                                      savedTo = 'invoice_manager_backup_$timestamp.zip';
                                    } else {
                                      // Desktop: native save dialog. file_saver's
                                      // dialog hangs on macOS, so we draw our own.
                                      try {
                                        savedTo = await NativeActionsService.saveFile(
                                          name: 'invoice_manager_backup_$timestamp.zip',
                                          bytes: zipData,
                                        );
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Error exporting backup: $e'),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        }
                                        return;
                                      }
                                      if (savedTo == null) {
                                        return; // User cancelled.
                                      }
                                    }
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            kIsWeb
                                                ? 'Data exported successfully'
                                                : 'Data exported to $savedTo',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.download),
                                  label: const Text('Export Backup'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    final result = await FilePicker.pickFiles(
                                      type: FileType.custom,
                                      allowedExtensions: ['zip'],
                                    );
                                    if (result.isNotEmpty) {
                                      final appRepo = context.read<AppRepository>();
                                      final backupService = BackupService(appRepo.database);
                                      final bytes = await result.first.readAsBytes();
                                      final summary = await backupService.importData(bytes);

                                      appRepo.notifyAfterImport();

                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              summary.errors > 0
                                                  ? 'Imported with errors: ${summary.invoices} '
                                                        'invoices, ${summary.items} items, '
                                                        '${summary.errors} failed'
                                                  : 'Data imported: ${summary.invoices} invoices, '
                                                        '${summary.items} items',
                                            ),
                                            backgroundColor: summary.errors > 0
                                                ? Colors.red
                                                : null,
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.upload),
                                  label: const Text('Import Backup'),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Note: Import will replace all existing data with data from the backup.',
                              style: TextStyle(color: Colors.orange, fontSize: 12),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const ContractorsManagementModal(),
                    const ContractManagementModal(),
                    const CompaniesManagementModal(),
                    if (!kIsWeb) const GeneralSettingsModal(),
                    if (!kIsWeb) const EmailTemplateModal(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
