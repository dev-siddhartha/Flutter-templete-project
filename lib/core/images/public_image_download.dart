import 'dart:typed_data';

class PublicImageDownload {
  const PublicImageDownload({
    required this.bytes,
    required this.contentType,
    required this.validTill,
  });

  final Uint8List bytes;
  final String contentType;
  final DateTime validTill;
}
