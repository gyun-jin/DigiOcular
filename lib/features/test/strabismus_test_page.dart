import 'dart:convert'; //  추가된 부분: JSON 파싱을 위해 필요합니다.
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart' as image_picker;
import 'package:permission_handler/permission_handler.dart';
import 'strabismus_result_page.dart';

class StrabismusTestPage extends StatefulWidget {
  const StrabismusTestPage({super.key});

  @override
  State<StrabismusTestPage> createState() => _StrabismusTestPageState();
}

class _StrabismusTestPageState extends State<StrabismusTestPage> {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  final _imagePicker = image_picker.ImagePicker();

  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  bool _isSelfieMode = true;

  // Kotlin(안드로이드)와 통신하기 위한 통로(Method Channel) 이름 설정
  static const platform = MethodChannel('com.example.digiocular/mediapipe');

  CameraLensDirection get _preferredLensDirection =>
      _isSelfieMode ? CameraLensDirection.front : CameraLensDirection.back;

  @override
  void initState() {
    super.initState();
    _initCamera(lensDirection: _preferredLensDirection);
  }

  // 카메라 초기화 및 권한 요청 함수
  Future<void> _initCamera({
    CameraLensDirection lensDirection = CameraLensDirection.front,
  }) async {
    var status = await Permission.camera.request();
    if (status.isGranted) {
      try {
        _cameras = await availableCameras();
        // 사시 검사용이므로 전면 카메라(front)를 기본으로 찾음
        final selectedCamera = _cameras.firstWhere(
          (camera) => camera.lensDirection == lensDirection,
          orElse: () => _cameras.first,
        );

        _cameraController = CameraController(
          selectedCamera,
          ResolutionPreset.high, // 해상도 설정
          enableAudio: false, // 사진 촬영이므로 오디오는 끕니다
        );

        await _cameraController!.initialize();
        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
            _isSelfieMode =
                selectedCamera.lensDirection == CameraLensDirection.front;
          });
        }
      } catch (e) {
        debugPrint("카메라 초기화 오류: $e");
      }
    } else {
      debugPrint("카메라 권한이 거부되었습니다.");
    }
  }

  // 🌟 촬영 및 분석 요청 함수 (에러 방어 로직 추가됨)
  Future<void> _switchCamera() async {
    if (_isProcessing) return;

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

  Future<void> _captureAndAnalyze() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    if (_isProcessing) return;

    // 로딩 표시를 위해 상태 변경
    setState(() {
      _isProcessing = true;
      _isCameraInitialized = false;
    });

    try {
      final XFile file = await _cameraController!.takePicture();
      final imagePath = file.path;
      debugPrint("사진 촬영 완료. 경로: $imagePath");

      // 네이티브에 분석 요청하고 JSON 결과 받기
      final String resultJson = await platform.invokeMethod(
        'analyzeEyeDistances',
        {'imagePath': imagePath},
      );
      debugPrint("분석 완료. JSON: $resultJson");

      if (!mounted) return;

      // JSON 데이터를 미리 열어보고 문제가 없는지 확인합니다.
      final Map<String, dynamic> resultData = jsonDecode(resultJson);

      // 코틀린에서 에러 메시지를 보냈거나, 눈(cropRect) 데이터를 못 찾은 경우
      if (resultData.containsKey('error') || resultData['cropRect'] == null) {
        String errorMessage =
            resultData['error'] ??
            "얼굴이나 눈을 찾을 수 없습니다. 밝은 곳에서 가이드라인에 맞춰 다시 촬영해주세요.";
        _showErrorDialog(errorMessage);
        if (mounted) {
          setState(() {
            _isProcessing = false;
            _isCameraInitialized = true;
          });
        }
        return; // 결과 페이지로 넘어가지 않고 여기서 중단!
      }

      // 데이터가 정상적일 때만 결과 페이지로 이동
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => StrabismusResultPage(
            imagePath: imagePath,
            analysisJson: resultJson,
          ),
        ),
      ).then((_) {
        // 결과 페이지에서 돌아왔을 때 다시 카메라 프리뷰 보여주기
        if (mounted) {
          setState(() {
            _isProcessing = false;
            _isCameraInitialized = true;
          });
        }
      });
    } on PlatformException catch (e) {
      debugPrint("분석 실패: '${e.message}'.");
      _showErrorDialog(e.message ?? "알 수 없는 오류");
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint("오류: $e");
      _showErrorDialog("촬영 또는 분석 중 문제가 발생했습니다.");
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isCameraInitialized = true;
        });
      }
    }
  }

  // 에러 다이얼로그
  Future<void> _pickGalleryImageAndAnalyze() async {
    if (_isProcessing) return;

    final pickedImage = await _imagePicker.pickImage(
      source: image_picker.ImageSource.gallery,
    );

    if (pickedImage == null) return;

    setState(() {
      _isProcessing = true;
      _isCameraInitialized = false;
    });

    try {
      final imagePath = pickedImage.path;
      debugPrint("Gallery image selected. Path: $imagePath");

      final String resultJson = await platform.invokeMethod(
        'analyzeEyeDistances',
        {'imagePath': imagePath},
      );
      debugPrint("遺꾩꽍 ?꾨즺. JSON: $resultJson");

      if (!mounted) return;

      final Map<String, dynamic> resultData = jsonDecode(resultJson);

      if (resultData.containsKey('error') || resultData['cropRect'] == null) {
        String errorMessage =
            resultData['error'] ??
            "?쇨뎬?대굹 ?덉쓣 李얠쓣 ???놁뒿?덈떎. 諛앹? 怨녹뿉??媛?대뱶?쇱씤??留욎떠 ?ㅼ떆 珥ъ쁺?댁＜?몄슂.";
        _showErrorDialog(errorMessage);
        if (mounted) {
          setState(() {
            _isProcessing = false;
            _isCameraInitialized = true;
          });
        }
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => StrabismusResultPage(
            imagePath: imagePath,
            analysisJson: resultJson,
          ),
        ),
      ).then((_) {
        if (mounted) {
          setState(() {
            _isProcessing = false;
            _isCameraInitialized = true;
          });
        }
      });
    } on PlatformException catch (e) {
      debugPrint("遺꾩꽍 ?ㅽ뙣: '${e.message}'.");
      _showErrorDialog(e.message ?? "?????녿뒗 ?ㅻ쪟");
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint("?ㅻ쪟: $e");
      _showErrorDialog("珥ъ쁺 ?먮뒗 遺꾩꽍 以?臾몄젣媛 諛쒖깮?덉뒿?덈떎.");
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isCameraInitialized = true;
        });
      }
    }
  }

  void _showErrorDialog(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("안내"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("확인"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // 페이지를 벗어날 때 카메라 리소스를 해제합니다.
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('사시 검사 (정면 응시)'), elevation: 0),
      body: _isCameraInitialized
          ? Stack(
              children: [
                // 1. 카메라 프리뷰 화면
                Positioned.fill(child: CameraPreview(_cameraController!)),

                // 2. 사용자가 얼굴을 맞출 수 있는 가이드라인 UI
                Center(
                  child: Container(
                    width: 280,
                    height: 380,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.greenAccent, width: 3),
                      borderRadius: BorderRadius.circular(150), // 타원형 느낌
                    ),
                  ),
                ),

                // 3. 촬영 및 분석 버튼
                Align(
                  alignment: Alignment.topRight,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Material(
                        color: Colors.black45,
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: _isSelfieMode ? '후면 카메라로 전환' : '셀카 모드로 전환',
                          onPressed: _isProcessing ? null : _switchCamera,
                          icon: const Icon(
                            Icons.cameraswitch,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                Align(
                  alignment: Alignment.bottomRight,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 24.0, bottom: 58.0),
                      child: Material(
                        color: Colors.black45,
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: '갤러리에서 사진 선택',
                          onPressed: _isProcessing
                              ? null
                              : _pickGalleryImageAndAnalyze,
                          icon: const Icon(
                            Icons.photo_library,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 50.0),
                    child: ElevatedButton(
                      onPressed: _captureAndAnalyze,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 16,
                        ),
                        backgroundColor: Colors.blueAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        '촬영 및 분석',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : const Center(
              // 카메라 로딩 중일 때 표시
              child: CircularProgressIndicator(),
            ),
    );
  }
}
