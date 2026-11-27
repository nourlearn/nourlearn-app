import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/data/images/image_store.dart';
import 'package:nourlearn/widgets/math_text.dart';

void main() {
  group('LaTeX between dollars (guide v1.13)', () {
    test('splits plain and LaTeX parts', () {
      expect(MathText.latexParts(r'احسب $\frac{1}{2}$ من 10'), ['احسب ', r'\frac{1}{2}', ' من 10']);
      expect(MathText.latexParts('بلا معادلات'), ['بلا معادلات']);
      expect(MathText.latexParts(r'سعر $5 بس'), [r'سعر $5 بس']);
      expect(MathText.hasMath(r'$x$'), isTrue);
    });
  });

  group('question pictures (guide v1.13)', () {
    test('type and size checks', () {
      expect(imageProblem(1000, 'image/png'), isNull);
      expect(imageProblem(1000, 'application/pdf'), isNotNull);
      expect(imageProblem(ImageStore.maxBytes + 1, 'image/jpeg'), contains('كبيرة'));
      expect(mimeOf('Photo.JPG'), 'image/jpeg');
    });
  });
}
