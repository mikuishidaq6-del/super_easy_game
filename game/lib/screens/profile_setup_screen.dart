import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../widgets/transplant_date_picker.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  DateTime? _transplantDate;
  String? _purpose;
  bool _consent = false;
  bool _saving = false;

  static const _purposes = [
    '毎日の体調を記録したい',
    '無理なく生活習慣を続けたい',
    'キャラクターを育てたい',
    'その他',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked =
        await showTransplantDatePicker(context, current: _transplantDate);
    if (picked != null) setState(() => _transplantDate = picked);
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty ||
        _transplantDate == null ||
        _purpose == null ||
        !_consent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('すべての項目を入力して同意してください')),
      );
      return;
    }

    setState(() => _saving = true);
    await context.read<GameProvider>().saveProfile(
          playerName: _nameController.text,
          transplantDate: _transplantDate!,
          usagePurpose: _purpose!,
          privacyConsent: _consent,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        title: const Text('はじめの設定'),
        centerTitle: true,
        backgroundColor: const Color(0xFFF6F7FB),
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const Text(
              'あなたの記録をはじめよう',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text('入力内容はこの端末内に保存されます。メールアドレスやパスワードは必要ありません。'),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              maxLength: 20,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'プレイヤー名',
                hintText: 'ニックネーム',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('輸注日'),
              subtitle: Text(
                _transplantDate == null
                    ? '日付を選択してください（これからの日付も選べます）'
                    : formatJapaneseDate(_transplantDate!),
              ),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: _pickDate,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _purpose,
              decoration: const InputDecoration(
                labelText: '利用目的',
                border: OutlineInputBorder(),
              ),
              items: _purposes
                  .map((purpose) => DropdownMenuItem(
                        value: purpose,
                        child: Text(purpose),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _purpose = value),
            ),
            const SizedBox(height: 16),
            CheckboxListTile(
              value: _consent,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('利用目的とプライバシーについて確認しました'),
              subtitle: const Text('入力した情報はこの端末内に保存されます。'),
              onChanged: (value) => setState(() => _consent = value ?? false),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('ゲームをはじめる'),
            ),
          ],
        ),
      ),
    );
  }
}