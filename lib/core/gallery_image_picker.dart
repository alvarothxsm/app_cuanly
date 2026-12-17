import 'package:image_picker/image_picker.dart';

/// Opens the device gallery and returns the picked image, or `null` if the
/// user cancels. Works on Android and web.
Future<XFile?> pickGalleryImage({
  double maxWidth = 1600,
  int imageQuality = 85,
}) {
  return ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: maxWidth,
    imageQuality: imageQuality,
  );
}
