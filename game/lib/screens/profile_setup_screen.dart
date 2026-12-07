import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/terms.dart';
import '../widgets/transplant_date_picker.dart';
import '../widgets/ui.dart';

/// はじめの設定（初回だけ）
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  DateTime? _transplantDate;
  bool _consent = false;
  bool _saving = false;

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
        !_consent) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('ニックネームと輸注日を入力して、「ご利用にあたって」に同意してください'),
          ),
        );
      return;
    }

    setState(() => _saving = true);
    await context.read<GameProvider>().saveProfile(
          playerName: _nameController.text,
          transplantDate: _transplantDate!,
          privacyConsent: _consent,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          children: [
            const Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('はじめまして', style: AppText.display),
                      SizedBox(height: 6),
                      Text(
                        'はじめに2つだけ教えてください。入力した内容は、この端末の中だけに保存されます。',
                        style: AppText.bodySub,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                CatImage(height: 96),
              ],
            ),
            const SizedBox(height: 20),
            const HomeScreenTip(),
            const SizedBox(height: 24),
            FieldBlock(
              label: 'ニックネーム',
              helper: 'アプリの中で呼ばれる名前です。本名でなくて大丈夫です。',
              child: TextField(
                controller: _nameController,
                maxLength: 20,
                textInputAction: TextInputAction.done,
                style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                decoration: const InputDecoration(
                  hintText: '例：ねこすき',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(height: 24),
            FieldBlock(
              label: '輸注日',
              helper: 'これからの日付も選べます。あとから設定で変えられます。',
              child: PickerField(
                value: _transplantDate == null
                    ? null
                    : formatJapaneseDate(_transplantDate!),
                placeholder: '日付を選ぶ',
                icon: Icons.calendar_today_outlined,
                onTap: _pickDate,
              ),
            ),
            const SizedBox(height: 28),
            Panel(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: () => showTermsDialog(context),
                    icon: const Icon(Icons.description_outlined),
                    label: const Text('「ご利用にあたって」を読む'),
                  ),
                  const Divider(indent: 8, endIndent: 8),
                  CheckboxListTile(
                    value: _consent,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    title: Text('「ご利用にあたって」を読み、同意します',
                        style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                    subtitle: const Text(
                      '医療行為ではないこと、データはこの端末の中だけに保存されることなど',
                      style: AppText.small,
                    ),
                    onChanged: (value) =>
                        setState(() => _consent = value ?? false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text('はじめる'),
            ),
          ],
        ),
      ),
    );
  }
}
