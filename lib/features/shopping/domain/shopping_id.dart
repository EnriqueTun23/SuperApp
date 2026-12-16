import 'dart:math';

final _random = Random.secure();

String newShoppingId(String prefix) {
  final suffix = List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  return '$prefix-$suffix';
}
