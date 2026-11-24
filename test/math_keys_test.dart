import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/data/billing/demo_billing.dart';
import 'package:nourlearn/data/billing/billing_repository.dart';
import 'package:nourlearn/domain/billing.dart';
import 'package:nourlearn/widgets/math_keys.dart';

void main() {
  test('keys: maths has ∫ and lim, chemistry has arrows and small digits, Arabic none', () {
    final math = mathKeysFor('math').map((k) => k.label);
    expect(math, containsAll(['√', 'x²', 'xⁿ', 'a/b', 'π', '∫', 'lim', 'sin']));
    final chem = mathKeysFor('chemistry').map((k) => k.label);
    expect(chem, containsAll(['→', '⇌', '₂', '⁺']));
    expect(hasMathKeys('arabic'), isFalse);
    expect(hasMathKeys('english'), isFalse);
    expect(hasMathKeys('physics'), isTrue);
  });

  test('insert at the cursor, caret inside the brackets', () {
    final c = TextEditingController(text: 'x + ');
    c.selection = const TextSelection.collapsed(offset: 4);
    insertMathKey(c, const MathKey('√', '√()', caretBack: 1));
    expect(c.text, 'x + √()');
    expect(c.selection.baseOffset, 6);
    insertMathKey(c, const MathKey('x²', '²'));
    expect(c.text, 'x + √(²)');

    final fresh = TextEditingController(text: 'H');
    insertMathKey(fresh, const MathKey('₂', '₂'));
    expect(fresh.text, 'H₂');

    final frac = TextEditingController();
    insertMathKey(frac, const MathKey('a/b', '()/()', caretBack: 4));
    expect(frac.selection.baseOffset, 1);
    final integral = mathKeysFor('math').firstWhere((k) => k.label == '∫');
    final i = TextEditingController();
    insertMathKey(i, integral);
    expect(i.text.substring(0, i.selection.baseOffset), '∫ (');
  });

  testWidgets('tapping a key writes into the field', (tester) async {
    final c = TextEditingController();
    await tester.pumpWidget(MaterialApp(
      theme: buildNoorTheme(Brightness.dark),
      home: Scaffold(body: Column(children: [TextField(controller: c), MathKeysBar(controller: c, subjectKey: 'math')])),
    ));
    await tester.tap(find.text('π'));
    await tester.pump();
    expect(c.text, 'π');
  });

  test('promo codes: create, switch off, expiry', () async {
    final repo = DemoBillingRepository(delay: Duration.zero);
    expect(await repo.promoPercent('noor10'), 10);
    await repo.savePromo(PromoCode(code: 'EID20', percent: 20, until: DateTime.now().add(const Duration(days: 3))));
    expect(await repo.promoPercent('EID20'), 20);
    await repo.savePromo(const PromoCode(code: 'EID20', percent: 20, active: false));
    expect(() => repo.promoPercent('EID20'), throwsA(isA<BillingException>()));
    await repo.savePromo(PromoCode(code: 'OLD', percent: 5, until: DateTime.now().subtract(const Duration(days: 1))));
    expect(() => repo.promoPercent('OLD'), throwsA(isA<BillingException>()));
    expect((await repo.promos()).length, 3);
  });
}
