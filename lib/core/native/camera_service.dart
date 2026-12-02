import 'dart:io';

import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';

class CameraService {
  static List<CameraDescription>? _cameras;

  static Future<List<CameraDescription>> available() async {
    _cameras ??= await availableCameras();
    return _cameras!;
  }

  static Future<String> savePhoto(XFile file) async {
    final dir = await getApplicationDocumentsDirectory();
    final target = File(
      '${dir.path}/receipts/${DateTime.now().millisecondsSinceEpoch}_${file.name}',
    );
    await target.parent.create(recursive: true);
    await File(file.path).copy(target.path);
    return target.path;
  }
}
