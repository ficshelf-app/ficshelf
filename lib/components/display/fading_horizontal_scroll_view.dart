import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class FadingHorizontalScrollView extends HookWidget {
  final Widget child;

  const FadingHorizontalScrollView({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scrollController = useScrollController();
    final showLeftFade = useState(false);
    final showRightFade = useState(true);

    void onScroll() {
      if (!scrollController.hasClients) return;
      final position = scrollController.position;
      showLeftFade.value = position.pixels > 0;
      showRightFade.value = position.pixels < position.maxScrollExtent;
    }

    useEffect(() {
      // Initial check after build
      WidgetsBinding.instance.addPostFrameCallback((_) => onScroll());
      scrollController.addListener(onScroll);
      return () => scrollController.removeListener(onScroll);
    }, [scrollController]);

    return ShaderMask(
      shaderCallback: (Rect bounds) {
        return LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            showLeftFade.value ? Colors.transparent : Colors.white,
            Colors.white,
            Colors.white,
            showRightFade.value ? Colors.transparent : Colors.white,
          ],
          stops: const [0.0, 0.1, 0.9, 1.0],
        ).createShader(bounds);
      },
      blendMode: BlendMode.dstIn,
      child: SingleChildScrollView(
        controller: scrollController,
        scrollDirection: Axis.horizontal,
        child: child,
      ),
    );
  }
}
