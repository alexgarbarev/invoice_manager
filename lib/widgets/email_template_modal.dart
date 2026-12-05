import 'package:flutter/material.dart';

import '../common/settings_store.dart';
import '../services/email_template.dart';

/// Desktop-only settings: recipients and template for the email draft
/// opened from an invoice. Placeholders in Subject and Body are replaced
/// with invoice data when the draft is composed.
class EmailTemplateModal extends StatefulWidget {
  const EmailTemplateModal({super.key});

  @override
  State<EmailTemplateModal> createState() => _EmailTemplateModalState();
}

class _EmailTemplateModalState extends State<EmailTemplateModal> {
  late final TextEditingController _from;
  late final TextEditingController _to;
  late final TextEditingController _cc;
  late final TextEditingController _subject;
  late final TextEditingController _body;

  @override
  void initState() {
    super.initState();
    _from = TextEditingController(text: settingsStore.emailFrom ?? '');
    _to = TextEditingController(text: settingsStore.emailTo ?? '');
    _cc = TextEditingController(text: settingsStore.emailCc ?? '');
    _subject = TextEditingController(text: settingsStore.emailSubject ?? '');
    _body = TextEditingController(text: settingsStore.emailBody ?? '');
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _cc.dispose();
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    settingsStore.emailFrom = _from.text.trim();
    settingsStore.emailTo = _to.text.trim();
    settingsStore.emailCc = _cc.text.trim();
    settingsStore.emailSubject = _subject.text.trim();
    settingsStore.emailBody = _body.text.trim();
    await settingsStore.save();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Email template saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Email Template',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Used for the email draft opened from an invoice (macOS). '
            'Placeholders in Subject and Body are replaced with invoice data.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _from,
            decoration: const InputDecoration(
              labelText: 'From',
              hintText: 'Sender address when Mail has several accounts',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _to,
            decoration: const InputDecoration(
              labelText: 'TO',
              hintText:
                  'Several recipients: comma-separated; Name <email> allowed',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cc,
            decoration: const InputDecoration(
              labelText: 'CC',
              hintText:
                  'Several recipients: comma-separated; Name <email> allowed',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _subject,
            decoration: const InputDecoration(labelText: 'Subject'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _body,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Body'),
          ),
          const SizedBox(height: 24),
          const Text(
            'Available variables',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          for (final (placeholder, description) in EmailTemplate.variables)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: SelectableText(
                      placeholder,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  Expanded(
                    child: SelectableText(
                      description,
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: _save,
              child: const Text('Save template'),
            ),
          ),
        ],
      ),
    );
  }
}
