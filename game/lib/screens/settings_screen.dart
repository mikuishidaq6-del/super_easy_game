import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/game_provider.dart';
import '../widgets/transplant_date_picker.dart';

/// 設定画面：プレイヤー名と輸注日を変更する
/// （輸注日は治療の都合で延期になることがあるため）
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _nameController;
  DateTime? _transplantDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final game = context.read<GameProvider>();
    _nameController = TextEditingController(text: game.playerName ?? '');
    _transplantDate = game.transplantDate;
  }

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

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty || _transplantDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('プレイヤー名と輸注日を入力してください')),
      );
      return;
    }

    setState(() => _saving = true);
    final game = context.read<GameProvider>();
    await game.updateProfile(
      playerName: _nameController.text,
      transplantDate: _transplantDate!,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('保存しました')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final changedDate = _transplantDate != null &&
        game.transplantDate != null &&
        !DateUtils.isSameDay(_transplantDate, game.transplantDate);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        title: const Text('設定'),
        centerTitle: true,
        backgroundColor: const Color(0xFFF6F7FB),
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            TextField(
              controller: _nameController,
              maxLength: 20,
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
                    ? '日付を選択してください'
                    : formatJapaneseDate(_transplantDate!),
              ),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: _pickDate,
            ),
            if (changedDate)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4EA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '輸注日を ${formatJapaneseDate(game.transplantDate!)} から '
                  '${formatJapaneseDate(_transplantDate!)} に変更します。\n'
                  'これまでの記録はそのまま残ります。',
                  style: const TextStyle(fontSize: 13, height: 1.5),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('保存する'),
            ),
          ],
        ),
      ),
    );
  }
}
