import 'package:flutter/foundation.dart';

// ponytail: shared notifier for tab-tap→search-focus, inline with its listener owner
final librarySearchFocusRequests = ValueNotifier(0);

void requestLibrarySearchFocus() {
  librarySearchFocusRequests.value++;
}
