import 'package:ficshelf/services/kindle_email_service.dart';

KindleEmailSender createKindleEmailSender() {
  return (_, _) async {
    throw UnsupportedError('Kindle email sharing is not available on this platform.');
  };
}
