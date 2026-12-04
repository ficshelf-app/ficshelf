import 'dart:typed_data';

import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/features/download/download_screen.dart';
import 'package:ficshelf/features/download/use_download_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_harness.dart';

void main() {
  DownloadControllerState makeState({
    DownloadedFic? download,
    String? errorMessage,
    bool bookFusionEnabled = false,
    String? bookFusionStage,
    bool isWorking = false,
  }) => (
    fic: createTestFic(title: 'Test Fic'),
    isWorking: isWorking,
    download: download,
    errorMessage: errorMessage,
    bookFusionEnabled: bookFusionEnabled,
    bookFusionStage: bookFusionStage,
    onSave: () async {},
    onShare: () async {},
    onUploadToBookFusion: () async {},
    onRetry: () {},
  );

  Widget wrap(DownloadControllerState state) => M3ETheme(
    data: Themes.m3e,
    child: MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Scaffold(body: DownloadBody(controller: state)),
      ),
    ),
  );

  testWidgets('shows wavy progress while downloading and one spinner while uploading', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(makeState()));
    expect(find.byType(M3EProgressIndicator), findsOneWidget);
    expect(find.text('Downloading your eBook…'), findsOneWidget);

    final epub = DownloadedFic(bytes: Uint8List(2048), fileName: 'test-fic.epub');
    await tester.pumpWidget(wrap(makeState(download: epub, bookFusionEnabled: true)));
    await tester.pump();
    expect(find.text('test-fic.epub'), findsOneWidget);
    expect(find.byType(M3EProgressIndicator), findsNothing);

    await tester.pumpWidget(
      wrap(
        makeState(
          download: epub,
          bookFusionEnabled: true,
          bookFusionStage: 'Uploading...',
          isWorking: true,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Uploading...'), findsOneWidget);
    expect(find.byType(M3ELoadingIndicator), findsOneWidget);
    expect(find.byType(M3EProgressIndicator), findsNothing);
  });

  testWidgets('renders error state with retry callback', (tester) async {
    await tester.pumpWidget(wrap(makeState(errorMessage: 'Network unavailable')));
    expect(find.text("Couldn't download the ebook"), findsOneWidget);
    expect(find.text('Network unavailable'), findsOneWidget);
  });
}
