import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/images_state.dart';
import '../app/theme.dart';

/// A question's picture (guide v1.13), loaded only when shown.
class QuestionImage extends ConsumerWidget {
  const QuestionImage(this.imageId, {super.key, this.maxHeight = 260});

  final String imageId;
  final double maxHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    return ref.watch(imageBytesProvider(imageId)).when(
          loading: () => SizedBox(height: 120, child: Center(child: CircularProgressIndicator(color: palette.accentText))),
          error: (e, _) => Text('ما قدرنا نحمّل الصورة', style: TextStyle(color: palette.muted)),
          data: (bytes) => bytes == null
              ? const SizedBox.shrink()
              : ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: maxHeight),
                    child: Image.memory(bytes, fit: BoxFit.contain),
                  ),
                ),
        );
  }
}
