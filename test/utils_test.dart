import 'package:charge_app/core/utils/format.dart';
import 'package:charge_app/core/utils/plates.dart';
import 'package:charge_app/core/utils/youtube.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Fmt.kg retire les décimales inutiles', () {
    expect(Fmt.kg(80), '80');
    expect(Fmt.kg(82.5), '82,5');
    expect(Fmt.kg(null), '—');
  });

  test('Fmt.clock et restLabel', () {
    expect(Fmt.clock(90), '1:30');
    expect(Fmt.clock(5), '0:05');
    expect(Fmt.restLabel(45), '45 s');
    expect(Fmt.restLabel(120), '2 min');
    expect(Fmt.restLabel(90), '1 min 30');
  });

  test('platesFor décompose la charge par côté (barre de 20 kg)', () {
    expect(platesFor(20), isEmpty);
    final List<double> sizes = platesFor(100).map((PlateBlock p) => p.size).toList();
    expect(sizes, <double>[25, 15]); // 40 kg par côté
    expect(platesFor(60).map((PlateBlock p) => p.size).toList(), <double>[20]);
  });

  test('youtubeId reconnaît watch, shorts et youtu.be', () {
    expect(youtubeId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    expect(youtubeId('https://youtu.be/dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    expect(youtubeId('https://www.youtube.com/shorts/dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    expect(youtubeId('https://exemple.com/video'), isNull);
  });
}
