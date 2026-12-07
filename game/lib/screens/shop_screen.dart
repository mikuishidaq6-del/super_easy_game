import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/food.dart';
import '../models/game_models.dart';
import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

/// ショップ：コインでごはんを買う
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final gargle = HealthActivity.all.firstWhere((a) => a.id == 'gargle');

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            ScreenHeading(
              title: 'ショップ',
              subtitle: 'ごはんを買うと、ホームで猫にあげられます。',
              trailing: CoinChip(coins: game.coins, large: true),
            ),
            const SizedBox(height: 20),
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < foodItems.length; i++) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    _FoodRow(food: foodItems[i]),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'コインは、毎日の体調の入力で🪙${GameProvider.dailyCoinReward}、'
              'うがい1回で🪙${gargle.coinReward}もらえます。',
              style: AppText.label,
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  final FoodItem food;

  const _FoodRow({required this.food});

  void _show(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _buy(BuildContext context, GameProvider game) async {
    final shortBy = food.price - game.coins;
    final ok = await game.buyFood(food.id, food.price);
    if (!context.mounted) return;
    _show(context, ok ? '${food.name}を買いました' : 'コインがあと$shortBy枚たりません');
  }

  Future<void> _feed(BuildContext context, GameProvider game) async {
    final ok = await game.feedPet(food.id, food.hungerGain);
    if (!context.mounted) return;
    _show(context, ok ? '${food.name}をあげました' : '猫はおなかいっぱいです');
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final unlocked = game.playerLevel >= food.unlockLevel;
    final owned = game.foodInventory[food.id] ?? 0;
    final affordable = game.coins >= food.price;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: unlocked ? AppColors.coinSoft : AppColors.canvas,
              shape: BoxShape.circle,
            ),
            child: Text(unlocked ? food.emoji : '🔒',
                style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.name,
                  style: AppText.headline.copyWith(
                    color: unlocked ? AppColors.ink : AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 2),
                if (unlocked) ...[
                  Text('まんぷく +${food.hungerGain}', style: AppText.label),
                  Text('もっている $owned', style: AppText.small),
                ] else
                  Text('レベル${food.unlockLevel}で買えるようになります',
                      style: AppText.label),
              ],
            ),
          ),
          if (unlocked)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FilledButton(
                  onPressed: () => _buy(context, game),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(96, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    backgroundColor:
                        affordable ? AppColors.coin : AppColors.coinSoft,
                    foregroundColor: AppColors.ink,
                    textStyle: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  child: Text('🪙${food.price} 買う'),
                ),
                if (owned > 0)
                  TextButton(
                    onPressed: () => _feed(context, game),
                    child: const Text('あげる'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
