import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/widgets/math_text.dart';

Widget _host(String text) => MaterialApp(
      home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: Center(child: MathText(text)))),
    );

void main() {
  test('knows when there is maths to draw', () {
    expect(MathText.hasMath('2^(x)'), isTrue);
    expect(MathText.hasMath('(x+1)/(x-1)'), isTrue);
    expect(MathText.hasMath('√(2)'), isTrue);
    expect(MathText.hasMath('lim(x→0) sin x'), isTrue);
    expect(MathText.hasMath('اشرحلي النهايات'), isFalse);
    expect(MathText.hasMath('طلع 0/0'), isFalse);
  });

  testWidgets('a power is drawn raised, not as ^()', (tester) async {
    await tester.pumpWidget(_host('حل 2^(x) = 8'));
    expect(find.textContaining('^'), findsNothing);
    expect(find.text('x'), findsOneWidget); // the raised exponent
    expect(find.byType(Transform), findsWidgets);
  });

  testWidgets('a fraction stacks its parts', (tester) async {
    await tester.pumpWidget(_host('(x+1)/(x−1)'));
    expect(find.text('x+1'), findsOneWidget);
    expect(find.text('x−1'), findsOneWidget);
    expect(tester.getTopLeft(find.text('x+1')).dy, lessThan(tester.getTopLeft(find.text('x−1')).dy));
  });

  testWidgets('roots, logs, limits and integrals', (tester) async {
    await tester.pumpWidget(_host('√(a^2+b^2) و log_a(x) و lim(x→2) و ∫_0^1 x dx'));
    expect(find.text('√'), findsOneWidget);
    expect(find.text('log'), findsOneWidget);
    expect(find.text('lim'), findsOneWidget);
    expect(find.text('x→2'), findsOneWidget);
    expect(find.text('∫'), findsOneWidget);
  });

  testWidgets('text still being typed does not break', (tester) async {
    await tester.pumpWidget(_host('√(x+'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(_host('x^'));
    expect(tester.takeException(), isNull);
  });
}
