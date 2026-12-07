import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/terms.dart';
import '../widgets/transplant_date_picker.dart';
import '../widgets/ui.dart';

/// 設定画面：ニックネームと輸注日を変更する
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
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (_nameController.text.trim().isEmpty || _transplantDate == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('ニックネームと輸注日を入力してください')),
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
    messenger.showSnackBar(const SnackBar(content: Text('保存しました')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final changedDate = _transplantDate != null &&
        game.transplantDate != null &&
        !DateUtils.isSameDay(_transplantDate, game.transplantDate);

    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            FieldBlock(
              label: 'ニックネーム',
              child: TextField(
                controller: _nameController,
                maxLength: 20,
                style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
            const SizedBox(height: 24),
            FieldBlock(
              label: '輸注日',
              helper: '延期などで日にちが変わったら、ここで変更してください。',
              child: PickerField(
                value: _transplantDate == null
                    ? null
                    : formatJapaneseDate(_transplantDate!),
                placeholder: '日付を選ぶ',
                icon: Icons.calendar_today_outlined,
                onTap: _pickDate,
              ),
            ),
            if (changedDate) ...[
              const SizedBox(height: 12),
              Panel(
                color: AppColors.warnSoft,
                borderColor: AppColors.warnLine,
                padding: const EdgeInsets.all(14),
                child: Text(
                  '輸注日を ${formatJapaneseDate(game.transplantDate!)} から '
                  '${formatJapaneseDate(_transplantDate!)} に変更します。'
                  'これまでの記録はそのまま残ります。',
                  style: AppText.body.copyWith(fontSize: 14),
                ),
              ),
            ],
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text('保存する'),
            ),
            const SizedBox(height: 40),
            const HomeScreenTip(),
            const SizedBox(height: 12),
            Panel(
              padding: EdgeInsets.zero,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.panel),
                ),
                leading: const Icon(Icons.description_outlined,
                    color: AppColors.primary),
                title: Text('ご利用にあたって',
                    style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                subtitle: const Text('医療行為ではないこと・データの保存場所など',
                    style: AppText.small),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showTermsDialog(context),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '移植支援アプリβ',
              textAlign: TextAlign.center,
              style: AppText.small,
            ),
          ],
        ),
      ),
    );
  }
}
