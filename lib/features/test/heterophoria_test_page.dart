import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';

import 'heterophoria_result_page.dart';

class HeterophoriaTestPage extends StatefulWidget {
  const HeterophoriaTestPage({Key? key}) : super(key: key);

  @override
  State<HeterophoriaTestPage> createState() =>
      _HeterophoriaTestPageState();
}

class _HeterophoriaTestPageState extends State<HeterophoriaTestPage> {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];

  bool _isCameraInitialized = false;
  bool _isRecording = false;
  bool _isSelfieMode = true;

  // 촬영 종료~분석~결과 이동 동안 카메라 화면 숨김
  bool _isProcessing = false;

  // 0: 대기
  // 1: 빨강 0~5초
  // 2: 주황 5~10초
  // 3: 초록 10~15초
  int _testPhase = 0;

  int _remainingSeconds = 5;

  Timer? _timer;

  static const platform =
  MethodChannel('com.example.digiocular/mediapipe');

  CameraLensDirection get _preferredLensDirection => _isSelfieMode
      ? CameraLensDirection.front
      : CameraLensDirection.back;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera({
    CameraLensDirection lensDirection = CameraLensDirection.front,
  }) async {
    if (_isProcessing) return;

    var status = await Permission.camera.request();

    if (!status.isGranted) {
      debugPrint("카메라 권한 거부됨.");
      return;
    }

    try {
      _cameras = await availableCameras();

      final selectedCamera = _cameras.firstWhere(
            (camera) =>
        camera.lensDirection == lensDirection,
        orElse: () => _cameras.first,
      );

      final controller = CameraController(
        selectedCamera,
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
        _isSelfieMode =
            selectedCamera.lensDirection == CameraLensDirection.front;
      });
    } catch (e) {
      debugPrint("카메라 초기화 오류: $e");
    }
  }

  Future<void> _switchCamera() async {
    if (_isProcessing || _isRecording) return;

    final nextDirection = _isSelfieMode
        ? CameraLensDirection.back
        : CameraLensDirection.front;

    final hasCamera = _cameras.any(
          (camera) => camera.lensDirection == nextDirection,
    );

    if (!hasCamera) {
      debugPrint("Requested camera is not available: $nextDirection");
      return;
    }

    final previousController = _cameraController;

    setState(() {
      _cameraController = null;
      _isCameraInitialized = false;
    });

    await previousController?.dispose();
    await _initCamera(lensDirection: nextDirection);
  }

  Future<void> _startRecording() async {
    final controller = _cameraController;

    if (controller == null ||
        !controller.value.isInitialized) {
      return;
    }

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

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_remainingSeconds > 1) {
          setState(() {
            _remainingSeconds--;
          });
        } else {
          timer.cancel();
          _nextPhase();
        }
      },
    );
  }

  // ============================================================
  // 수정
  //
  // 기존에는 phase 2에서 영상을 pause해서
  // "눈을 실제로 가리고 있는 구간"이 영상에서 사라졌음.
  //
  // 이제 15초 전체를 끊김 없이 녹화.
  //
  // 0~5초   : 정상
  // 5~10초  : 눈 가림
  // 10~15초 : 가림 제거
  //
  // 실제 눈을 떼는 순간은 10.000초가 아니라
  // 분석 단계에서 visible false -> true가 된 프레임으로 찾음.
  // ============================================================

  Future<void> _nextPhase() async {
    if (!mounted) return;

    if (_testPhase == 1) {
      // 0~5초 종료
      // 녹화는 계속 진행

      setState(() {
        _testPhase = 2;
        _remainingSeconds = 5;
      });

      _startTimer();
    } else if (_testPhase == 2) {
      // 5~10초 눈 가림 구간 종료
      // 여기서 녹화를 resume할 필요 없음.
      // 애초에 pause하지 않았으므로 계속 녹화 중.

      setState(() {
        _testPhase = 3;
        _remainingSeconds = 5;
      });

      _startTimer();
    } else if (_testPhase == 3) {
      setState(() {
        _testPhase = 0;
      });

      _stopRecordingAndAnalyze();
    }
  }

  Future<void> _stopRecordingAndAnalyze() async {
    final controller = _cameraController;

    if (controller == null ||
        !controller.value.isRecordingVideo) {
      return;
    }

    if (_isProcessing) return;

    _timer?.cancel();

    // 즉시 처리 화면으로 전환
    setState(() {
      _isProcessing = true;
      _isRecording = false;
      _isCameraInitialized = false;
    });

    await Future.delayed(
      const Duration(milliseconds: 50),
    );

    try {
      // 전체 15초 영상
      final XFile videoFile =
      await controller.stopVideoRecording();

      final String videoPath =
          videoFile.path;

      try {
        await controller.pausePreview();
      } catch (_) {}

      await controller.dispose();

      _cameraController = null;

      // 분석 요청
      final String resultJson =
      await platform.invokeMethod(
        'analyzePhoriaVideo',
        {
          'videoPath': videoPath,
        },
      );

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              HeterophoriaResultPage(
                analysisJson: resultJson,
              ),
        ),
      );

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
      });

      await _initCamera(lensDirection: _preferredLensDirection);
    } on PlatformException catch (e) {
      if (!mounted) return;

      _showErrorDialog(
        e.message ?? "영상 분석 실패",
      );

      setState(() {
        _isProcessing = false;
      });

      await _initCamera(lensDirection: _preferredLensDirection);
    } catch (e) {
      if (!mounted) return;

      _showErrorDialog(
        e.toString(),
      );

      setState(() {
        _isProcessing = false;
      });

      await _initCamera(lensDirection: _preferredLensDirection);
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
            onPressed: () =>
                Navigator.pop(context),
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
    if (!_isRecording) {
      return Colors.orangeAccent;
    }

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

  Color _getFixationDotColor() =>
      _getGuideColor();

  @override
  Widget build(BuildContext context) {
    if (_isProcessing) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('사위 검사'),
          backgroundColor:
          Colors.transparent,
          elevation: 0,
        ),
        body: Container(
          color: Colors.transparent,
          alignment:
          Alignment.center,
          child:
          const CircularProgressIndicator(
            color:
            Colors.orangeAccent,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title:
        const Text(
          '사위 검사 (영상 촬영)',
        ),
        backgroundColor:
        Colors.transparent,
        elevation: 0,
      ),

      body: _isCameraInitialized &&
          _cameraController != null
          ? Stack(
        children: [
          // 카메라
          Positioned.fill(
            child: CameraPreview(
              _cameraController!,
            ),
          ),

          // 얼굴 가이드
          Center(
            child: Container(
              width: 280,
              height: 380,
              decoration:
              BoxDecoration(
                border:
                Border.all(
                  color:
                  _getGuideColor(),
                  width: 3,
                ),
                borderRadius:
                BorderRadius.circular(
                  150,
                ),
              ),
            ),
          ),

          // 중앙 주시점
          Center(
            child: Container(
              width: 12,
              height: 12,
              decoration:
              BoxDecoration(
                color:
                _getFixationDotColor(),
                shape:
                BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _getFixationDotColor()
                        .withOpacity(
                      0.6,
                    ),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),

          // Camera switch button
          Align(
            alignment:
            Alignment.topRight,
            child: SafeArea(
              child: Padding(
                padding:
                const EdgeInsets.all(
                  16.0,
                ),
                child: Material(
                  color:
                  Colors.black45,
                  shape:
                  const CircleBorder(),
                  child: IconButton(
                    tooltip:
                    _isSelfieMode
                        ? '후면 카메라로 전환'
                        : '셀카 모드로 전환',
                    onPressed:
                    _isRecording || _isProcessing
                        ? null
                        : _switchCamera,
                    icon:
                    const Icon(
                      Icons.cameraswitch,
                      color:
                      Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),

          Align(
            alignment:
            Alignment.bottomCenter,
            child: Padding(
              padding:
              const EdgeInsets.only(
                bottom: 50.0,
              ),
              child: GestureDetector(
                onTap: _isRecording
                    ? _stopRecordingAndAnalyze
                    : _startRecording,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration:
                  BoxDecoration(
                    shape:
                    BoxShape.circle,
                    border:
                    Border.all(
                      color:
                      Colors.white,
                      width: 4,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width:
                      _isRecording
                          ? 30
                          : 60,
                      height:
                      _isRecording
                          ? 30
                          : 60,
                      decoration:
                      BoxDecoration(
                        color:
                        Colors.red,
                        borderRadius:
                        BorderRadius.circular(
                          _isRecording
                              ? 8
                              : 30,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      )
          : const Center(
        child:
        CircularProgressIndicator(
          color:
          Colors.orangeAccent,
        ),
      ),
    );
  }
}
