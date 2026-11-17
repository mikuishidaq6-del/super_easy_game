import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';

class FoodItem {
  final String id;
  final String name;
  final String emoji;
  final int price;
  final int hungerGain;
  final int unlockLevel;

  const FoodItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.price,
    required this.hungerGain,
    required this.unlockLevel,
  });
}

const foodItems = [
  FoodItem(
    id: 'milk',
    name: 'やさしいミルク',
    emoji: '🥛',
    price: 10,
    hungerGain: 15,
    unlockLevel: 1,
  ),
  FoodItem(
    id: 'fish',
    name: 'おさかな',
    emoji: '🐟',
    price: 25,
    hungerGain: 30,
    unlockLevel: 3,
  ),
  FoodItem(
    id: 'cake',
    name: 'ごほうびケーキ',
    emoji: '🍰',
    price: 50,
    hungerGain: 50,
    unlockLevel: 5,
  ),
];

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    return Container(
      color: const Color(0xFFFFF7EC),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'ペットショップ',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                  ),
                ),
                Text(
                  '🪙 ${game.coins}',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('プレイヤーレベル ${game.playerLevel}。レベルが上がると新しい食べ物が開放されます。'),
            const SizedBox(height: 18),
            ...foodItems.map((food) => _FoodCard(food: food)),
          ],
        ),
      ),
    );
  }
}

class _FoodCard extends StatelessWidget {
  final FoodItem food;

  const _FoodCard({required this.food});

  Future<void> _buy(BuildContext context) async {
    final game = context.read<GameProvider>();
    await game.buyFood(food.id, food.price);
  }

  Future<void> _feed(BuildContext context) async {
    final game = context.read<GameProvider>();
    final success = await game.feedPet(food.id, food.hungerGain);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? '${food.name}を食べました' : '食べ物がないか、おなかがいっぱいです'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final unlocked = game.playerLevel >= food.unlockLevel;
    final owned = game.foodInventory[food.id] ?? 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: unlocked ? Colors.white : const Color(0xFFF0ECE7),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Text(
              unlocked ? food.emoji : '🔒',
              style: const TextStyle(fontSize: 42),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(food.name,
                      style: const TextStyle(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(
                    unlocked
                        ? '満腹度 +${food.hungerGain} / 所持 $owned'
                        : 'プレイヤーレベル ${food.unlockLevel} で解放',
                  ),
                ],
              ),
            ),
            if (unlocked)
              Column(
                children: [
                  OutlinedButton(
                    onPressed: () => _buy(context),
                    child: Text('🪙 ${food.price}'),
                  ),
                  TextButton(
                    onPressed: owned > 0 ? () => _feed(context) : null,
                    child: const Text('食べさせる'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
