import 'package:flutter/foundation.dart';

final ValueNotifier<int> librarySearchFocusRequests = ValueNotifier(0);

void requestLibrarySearchFocus() {
  librarySearchFocusRequests.value++;
}
