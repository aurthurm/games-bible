import 'dart:math';

List<String> shuffledOptions(List<String> options, int seed) {
  final copy = [...options];
  final random = Random(seed);
  for (var index = copy.length - 1; index > 0; index--) {
    final swap = random.nextInt(index + 1);
    final current = copy[index];
    copy[index] = copy[swap];
    copy[swap] = current;
  }
  return copy;
}
