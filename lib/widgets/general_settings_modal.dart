import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../common/invoice_bookmarks.dart';
import '../common/settings_store.dart';

/// Desktop-only settings: where exported invoice PDFs are saved.
class GeneralSettingsModal extends StatefulWidget {
  const GeneralSettingsModal({super.key});

  @override
  State<GeneralSettingsModal> createState() => _GeneralSettingsModalState();
}

class _GeneralSettingsModalState extends State<GeneralSettingsModal> {
  Future<void> _chooseFolder() async {
    final path = await FilePicker.getDirectoryPath();
    if (path == null) {
      return; // User cancelled.
    }
    await InvoiceBookmarks.grant(path);
    if (!mounted) {
      return;
    }
    setState(() {});
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Invoice folder set to $path')));
  }

  Future<void> _resetFolder() async {
    await InvoiceBookmarks.revoke();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final folder = settingsStore.invoicesFolder;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.folder_open, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'General',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Where exported invoice PDFs are saved (macOS).',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          Text(
            folder ?? 'Default: system Downloads folder',
            style: const TextStyle(fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _chooseFolder,
                icon: const Icon(Icons.folder),
                label: const Text('Choose folder…'),
              ),
              const SizedBox(width: 16),
              OutlinedButton.icon(
                onPressed: folder == null ? null : _resetFolder,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset to default'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
