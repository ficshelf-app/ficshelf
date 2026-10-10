import 'package:flutter/foundation.dart';

final librarySearchFocusRequests = ValueNotifier(0);

void requestLibrarySearchFocus() {
  librarySearchFocusRequests.value++;
}
