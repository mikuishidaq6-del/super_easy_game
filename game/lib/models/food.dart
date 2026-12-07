/// ショップで買える食べ物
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
