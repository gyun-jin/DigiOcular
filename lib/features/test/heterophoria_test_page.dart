import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import 'heterophoria_result_page.dart';

class HeterophoriaTestPage extends StatefulWidget {
  const HeterophoriaTestPage({Key? key}) : super(key: key);

  @override
  State<HeterophoriaTestPage> createState() => _HeterophoriaTestPageState();
}

class _HeterophoriaTestPageState extends State<HeterophoriaTestPage> {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isRecording = false;

  // ✅ 추가: 촬영 종료~분석~결과 이동 동안 카메라 화면을 숨기기 위한 상태
  bool _isProcessing = false;

  int _testPhase = 0; // 0: 대기, 1: 빨강(5초), 2: 주황(5초), 3: 초록(5초)
  int _remainingSeconds = 5;
  Timer? _timer;

  static const platform = MethodChannel('com.example.digiocular/mediapipe');

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    if (_isProcessing) return;

    var status = await Permission.camera.request();
    if (!status.isGranted) {
      debugPrint("카메라 권한 거부됨.");
      return;
    }

    try {
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere(
            (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        frontCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _isCameraInitialized = true;
      });
    } catch (e) {
      debugPrint("카메라 초기화 오류: $e");
    }
  }

  Future<void> _startRecording() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isRecordingVideo) return;
    if (_isProcessing) return;

    try {
      await controller.startVideoRecording();
      setState(() {
        _isRecording = true;
        _testPhase = 1;
        _remainingSeconds = 5;
      });
      _startTimer();
    } catch (e) {
      debugPrint("녹화 시작 오류: $e");
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds > 1) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
        _nextPhase();
      }
    });
  }

  Future<void> _nextPhase() async {
    if (!mounted) return;
    final controller = _cameraController;
    if (controller == null) return;

    if (_testPhase == 1) {
      await controller.pauseVideoRecording();
      setState(() {
        _testPhase = 2;
        _remainingSeconds = 5;
      });
      _startTimer();
    } else if (_testPhase == 2) {
      await controller.resumeVideoRecording();
      setState(() {
        _testPhase = 3;
        _remainingSeconds = 5;
      });
      _startTimer();
    } else if (_testPhase == 3) {
      setState(() => _testPhase = 0);
      _stopRecordingAndAnalyze();
    }
  }

  Future<void> _stopRecordingAndAnalyze() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isRecordingVideo) return;
    if (_isProcessing) return;

    _timer?.cancel();

    // ✅ 1) 즉시 카메라 프리뷰를 숨기고(검은 화면+로딩) 렉처럼 보이는 걸 제거
    setState(() {
      _isProcessing = true;
      _isRecording = false;
      _isCameraInitialized = false; // build에서 프리뷰 대신 처리 화면 나오게
    });

    // ✅ 2) 화면이 먼저 바뀔 시간을 아주 조금 줌(중요)
    await Future.delayed(const Duration(milliseconds: 50));

    try {
      // ✅ 3) 녹화 종료 (파일 얻기)
      final XFile videoFile = await controller.stopVideoRecording();
      final videoPath = videoFile.path;

      // ✅ 4) 카메라 프리뷰/리소스 즉시 정리 (사용자에게 “카메라 꺼짐” 체감)
      try {
        await controller.pausePreview();
      } catch (_) {}
      await controller.dispose();
      _cameraController = null;

      // ✅ 5) 분석 호출 (이 동안은 로딩 화면 유지)
      final String resultJson =
      await platform.invokeMethod('analyzePhoriaVideo', {'videoPath': videoPath});

      if (!mounted) return;

      // ✅ 6) 결과 페이지로 이동
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => HeterophoriaResultPage(analysisJson: resultJson),
        ),
      );

      // ✅ 7) 돌아오면 카메라 다시 켜기
      if (!mounted) return;
      setState(() => _isProcessing = false);
      await _initCamera();
    } on PlatformException catch (e) {
      if (!mounted) return;
      _showErrorDialog(e.message ?? "영상 분석 실패");
      setState(() => _isProcessing = false);
      await _initCamera();
    } catch (e) {
      if (!mounted) return;
      _showErrorDialog(e.toString());
      setState(() => _isProcessing = false);
      await _initCamera();
    }
  }

  void _showErrorDialog(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("오류 발생"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("확인"),
          )
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }

  Color _getGuideColor() {
    if (!_isRecording) return Colors.orangeAccent;
    switch (_testPhase) {
      case 1:
        return Colors.red;
      case 2:
        return Colors.orange;
      case 3:
        return Colors.green;
      default:
        return Colors.orangeAccent;
    }
  }

  Color _getFixationDotColor() => _getGuideColor();

  @override
  Widget build(BuildContext context) {
    // 처리 중에는 “카메라 없는” 화면을 바로 보여줌
    if (_isProcessing) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('사위 검사'),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          child: const CircularProgressIndicator(color: Colors.orangeAccent),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('사위 검사 (영상 촬영)'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isCameraInitialized && _cameraController != null
          ? Stack(
        children: [
          Positioned.fill(
            child: CameraPreview(_cameraController!),
          ),
          Center(
            child: Container(
              width: 280,
              height: 380,
              decoration: BoxDecoration(
                border: Border.all(color: _getGuideColor(), width: 3),
                borderRadius: BorderRadius.circular(150),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: _getFixationDotColor(),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _getFixationDotColor().withOpacity(0.6),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 50.0),
              child: GestureDetector(
                onTap: _isRecording ? _stopRecordingAndAnalyze : _startRecording,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                  ),
                  child: Center(
                    child: Container(
                      width: _isRecording ? 30 : 60,
                      height: _isRecording ? 30 : 60,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(_isRecording ? 8 : 30),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          )
        ],
      )
          : const Center(
        child: CircularProgressIndicator(color: Colors.orangeAccent),
      ),
    );
  }
}