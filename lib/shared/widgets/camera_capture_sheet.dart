import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/native/camera_service.dart';

/// Full-screen camera UI. Pops with a saved local file path or null.
Future<String?> showCameraCapture(BuildContext context) async {
  final cams = await CameraService.available();
  if (cams.isEmpty) return null;
  if (!context.mounted) return null;

  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _CameraPage(cameras: cams),
    ),
  );
}

class _CameraPage extends StatefulWidget {
  final List<CameraDescription> cameras;
  const _CameraPage({required this.cameras});

  @override
  State<_CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<_CameraPage> {
  late CameraController _ctrl;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _ctrl = CameraController(widget.cameras.first, ResolutionPreset.medium);
    _ctrl.initialize().then((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _snap() async {
    if (!_ready) return;
    try {
      final shot = await _ctrl.takePicture();
      final path = await CameraService.savePhoto(shot);
      if (mounted) Navigator.of(context).pop(path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Camera error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Take photo'),
      ),
      body: _ready
          ? Stack(
              children: [
                Center(child: CameraPreview(_ctrl)),
                Positioned(
                  bottom: 40,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: FloatingActionButton.large(
                      backgroundColor: Colors.white,
                      onPressed: _snap,
                      child: const Icon(
                        Icons.camera_alt,
                        size: 36,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
