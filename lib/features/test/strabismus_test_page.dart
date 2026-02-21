import 'dart:convert'; // 🌟 추가된 부분: JSON 파싱을 위해 필요합니다.
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'strabismus_result_page.dart';

class StrabismusTestPage extends StatefulWidget {
  const StrabismusTestPage({Key? key}) : super(key: key);

  @override
  State<StrabismusTestPage> createState() => _StrabismusTestPageState();
}

class _StrabismusTestPageState extends State<StrabismusTestPage> {
  CameraController? _cameraController;
  bool _isCameraInitialized = false;

  // Kotlin(안드로이드)와 통신하기 위한 통로(Method Channel) 이름 설정
  static const platform = MethodChannel('com.example.digiocular/mediapipe');

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  // 카메라 초기화 및 권한 요청 함수
  Future<void> _initCamera() async {
    var status = await Permission.camera.request();
    if (status.isGranted) {
      try {
        final cameras = await availableCameras();
        // 사시 검사용이므로 전면 카메라(front)를 기본으로 찾음
        final frontCamera = cameras.firstWhere(
              (camera) => camera.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first,
        );

        _cameraController = CameraController(
          frontCamera,
          ResolutionPreset.high, // 해상도 설정
          enableAudio: false,    // 사진 촬영이므로 오디오는 끕니다
        );

        await _cameraController!.initialize();
        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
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
  Future<void> _captureAndAnalyze() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;

    // 로딩 표시를 위해 상태 변경
    setState(() => _isCameraInitialized = false);

    try {
      final XFile file = await _cameraController!.takePicture();
      final imagePath = file.path;
      debugPrint("사진 촬영 완료. 경로: $imagePath");

      // 네이티브에 분석 요청하고 JSON 결과 받기
      final String resultJson = await platform.invokeMethod('analyzeEyeDistances', {'imagePath': imagePath});
      debugPrint("분석 완료. JSON: $resultJson");

      if (!mounted) return;

      // 🌟 JSON 데이터를 미리 열어보고 문제가 없는지 확인합니다.
      final Map<String, dynamic> resultData = jsonDecode(resultJson);

      // 코틀린에서 에러 메시지를 보냈거나, 눈(cropRect) 데이터를 못 찾은 경우
      if (resultData.containsKey('error') || resultData['cropRect'] == null) {
        String errorMessage = resultData['error'] ?? "얼굴이나 눈을 찾을 수 없습니다. 밝은 곳에서 가이드라인에 맞춰 다시 촬영해주세요.";
        _showErrorDialog(errorMessage);
        if (mounted) setState(() => _isCameraInitialized = true);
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
        if (mounted) setState(() => _isCameraInitialized = true);
      });

    } on PlatformException catch (e) {
      debugPrint("분석 실패: '${e.message}'.");
      _showErrorDialog(e.message ?? "알 수 없는 오류");
      if (mounted) setState(() => _isCameraInitialized = true);
    } catch (e) {
      debugPrint("오류: $e");
      _showErrorDialog("촬영 또는 분석 중 문제가 발생했습니다.");
      if (mounted) setState(() => _isCameraInitialized = true);
    }
  }

  // 에러 다이얼로그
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
          )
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
      appBar: AppBar(
        title: const Text('사시 검사 (정면 응시)'),
        elevation: 0,
      ),
      body: _isCameraInitialized
          ? Stack(
        children: [
          // 1. 카메라 프리뷰 화면
          Positioned.fill(
            child: CameraPreview(_cameraController!),
          ),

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
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 50.0),
              child: ElevatedButton(
                onPressed: _captureAndAnalyze,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                  backgroundColor: Colors.blueAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                    '촬영 및 분석',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)
                ),
              ),
            ),
          )
        ],
      )
          : const Center(
        // 카메라 로딩 중일 때 표시
        child: CircularProgressIndicator(),
      ),
    );
  }
}