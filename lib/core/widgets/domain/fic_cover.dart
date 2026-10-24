import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/cover_engine.dart';
import 'package:ficshelf/core/widgets/domain/cover_templates.dart';
import 'package:material_ui/material_ui.dart';

/// Virtual canvas every cover is painted into once, then scale-blitted.
const double _coverCanvasWidth = coverCanvasWidth;
const double _coverCanvasHeight = coverCanvasHeight;

const int _maxCachedPictures = 500;

/// LRU cache of rendered cover [ui.Picture]s keyed on
/// `"<title>::<author>::<isDark>"`. A [ui.Picture] only retains vector
/// drawing commands, so caching hundreds of covers costs no bitmap memory.
final LinkedHashMap<String, ui.Picture> _pictureCache = LinkedHashMap();

/// Returns the cached cover picture for the given identity, recording it
/// first on a cache miss. The returned picture is owned by the cache — do
/// not dispose it.
ui.Picture acquireCoverPicture({
  required String title,
  required String author,
  required bool isDark,
}) {
  final key = '${title.trim()}::${author.trim()}::$isDark';
  final cached = _pictureCache.remove(key);
  if (cached != null) {
    _pictureCache[key] = cached;
    return cached;
  }

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, const .fromLTWH(0, 0, _coverCanvasWidth, _coverCanvasHeight))
    // Templates deliberately bleed past the canvas edges (the Linen Cloth
    // weave spans -450..1180 to guarantee edge-to-edge hatching). Clip so the
    // recorded picture stays exactly the cover rect instead of carrying that
    // off-canvas vector art in the cache.
    ..clipRect(const .fromLTWH(0, 0, _coverCanvasWidth, _coverCanvasHeight));
  final seed = CoverRandom.hashString('${title.trim()}::${author.trim()}');
  drawCoverTemplate(canvas, CoverRandom(seed), title, author, isDark);
  final picture = recorder.endRecording();

  while (_pictureCache.length >= _maxCachedPictures) {
    _pictureCache.remove(_pictureCache.keys.first)?.dispose();
  }
  _pictureCache[key] = picture;

  return picture;
}

/// Rasterizes the deterministic cover for [fic] to PNG bytes without any
/// widget tree, overlay, or [BuildContext]. Used for the BookFusion upload.
///
/// [ui.Picture.toImage] rasterizes a picture 1:1 and merely clips it to the
/// requested size — it does not scale. Since the cached picture is authored in
/// the [_coverCanvasWidth]x[_coverCanvasHeight] virtual canvas, it is re-blitted
/// into an export-sized picture under an explicit scale first. Without that,
/// any export size larger than the virtual canvas would leave the cover
/// unscaled in the top-left corner with empty bands along the right and bottom
/// edges, which is how covers ended up floating inside their frame.
Future<Uint8List?> renderFicCoverPng(
  Fic fic, {
  double width = 360,
  double height = 540,
  bool dark = false,
}) async {
  try {
    final picture = acquireCoverPicture(title: fic.title, author: fic.author, isDark: dark);
    final w = width.round();
    final h = height.round();

    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder, .fromLTWH(0, 0, w.toDouble(), h.toDouble()))
      ..scale(w / _coverCanvasWidth, h / _coverCanvasHeight)
      ..drawPicture(picture);
    final scaled = recorder.endRecording();

    final image = await scaled.toImage(w, h);
    final byteData = await image.toByteData(format: .png);
    image.dispose();
    scaled.dispose();
    return byteData?.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}

/// Deterministic vector cover placeholder for fics without downloaded cover
/// art. The design (template, palette, and layout details) is seeded purely
/// from the title and author, so the same fic always renders the same cover
/// on every platform.
///
/// Covers are painted once into a virtual 300x450 canvas and cached as a
/// [ui.Picture]; painting this widget is a sub-millisecond scale blit, which
/// keeps infinite scroll lists jank-free.
class FicCover extends StatelessWidget {
  const new({required this.fic, super.key, this.width = 80});
  final Fic fic;
  final double width;

  static const double aspectRatio = 1.5;

  static double heightFor(double width) => width * aspectRatio;

  static double radiusFor(double width) => switch (width) {
    < 60 => AppRadius.xs,
    < 120 => AppRadius.sm,
    _ => AppRadius.md,
  };

  static Widget placeholder(double width) =>
      CustomShimmer(width: width, height: heightFor(width), radius: radiusFor(width));

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == .dark;

    return SizedBox(
      width: width,
      height: heightFor(width),
      child: ClipRRect(
        borderRadius: .circular(radiusFor(width)),
        child: CustomPaint(
          painter: _CoverMasterPainter(title: fic.title, author: fic.author, isDark: isDark),
        ),
      ),
    );
  }
}

class _CoverMasterPainter extends CustomPainter {
  const new({required this.title, required this.author, required this.isDark});
  final String title;
  final String author;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final picture = acquireCoverPicture(title: title, author: author, isDark: isDark);

    canvas
      ..save()
      ..scale(size.width / _coverCanvasWidth, size.height / _coverCanvasHeight)
      ..drawPicture(picture)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _CoverMasterPainter oldDelegate) {
    return oldDelegate.title != title ||
        oldDelegate.author != author ||
        oldDelegate.isDark != isDark;
  }
}
