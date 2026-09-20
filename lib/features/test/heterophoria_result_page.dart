import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

import 'dart:convert';
import 'dart:io';

import 'package:syncfusion_flutter_charts/charts.dart';

import '../home/home_page.dart';

class ChartData {
  ChartData(
      this.time,
      this.posRight,
      this.posLeft,
      );

  final double time;
  final double posRight;
  final double posLeft;
}


// ============================================================
// 추가
// 한 시점의 정규화 홍채 좌표 + rR + rL + S
// ============================================================

class PhoriaMoment {
  final double rightIrisX;
  final double rightIrisY;

  final double leftIrisX;
  final double leftIrisY;

  final double rRight;
  final double rLeft;

  final double s;

  const PhoriaMoment({
    required this.rightIrisX,
    required this.rightIrisY,
    required this.leftIrisX,
    required this.leftIrisY,
    required this.rRight,
    required this.rLeft,
    required this.s,
  });

  factory PhoriaMoment.empty() {
    return PhoriaMoment(
      rightIrisX: double.nan,
      rightIrisY: double.nan,
      leftIrisX: double.nan,
      leftIrisY: double.nan,
      rRight: double.nan,
      rLeft: double.nan,
      s: double.nan,
    );
  }
}


class HeterophoriaResultPage extends StatefulWidget {
  final String analysisJson;

  const HeterophoriaResultPage({
    Key? key,
    required this.analysisJson,
  }) : super(key: key);

  @override
  State<HeterophoriaResultPage> createState() =>
      _HeterophoriaResultPageState();
}


class _HeterophoriaResultPageState
    extends State<HeterophoriaResultPage> {

  List<ChartData> chartData = [];

  late TooltipBehavior _tooltipBehavior;
  late ZoomPanBehavior _zoomPanBehavior;

  bool _isSaving = false;

  bool _hasIrisYData = false;


  // ==========================================================
  // 기존 MainActivity 값
  // ==========================================================

  double redS = double.nan;

  double greenS = double.nan;

  double sDelta = double.nan;

  double uncoverTimeSec = double.nan;

  String statusText = "분석 중...";

  Color statusColor = Colors.black;

  String? capturedImagePath;


  // ==========================================================
  // 기존 좌표 분석 변수
  // ==========================================================

  double baselineRight = double.nan;
  double baselineLeft = double.nan;

  double uncoverRight = double.nan;
  double uncoverLeft = double.nan;

  String coveredEye = "판별 불가";

  String changedEye = "판별 불가";

  double changedBefore = double.nan;
  double changedAfter = double.nan;

  double changedDelta = double.nan;


  // ==========================================================
  // 추가
  //
  // 가리기 전
  // 실제 가림 제거 순간
  // 가림 제거 후
  // ==========================================================

  PhoriaMoment beforeMoment =
  PhoriaMoment.empty();

  PhoriaMoment uncoverMoment =
  PhoriaMoment.empty();

  PhoriaMoment afterMoment =
  PhoriaMoment.empty();


  // 실제 visibility가 false -> true가 된 시점
  double actualUncoverTimeSec = double.nan;


  @override
  void initState() {
    super.initState();

    _tooltipBehavior = TooltipBehavior(
      enable: true,
      header: '홍채 위치 비율',
    );

    _zoomPanBehavior = ZoomPanBehavior(
      enablePinching: true,
      enablePanning: true,
      enableDoubleTapZooming: true,
    );

    _parseData();
  }


  // ==========================================================
  // 값 읽기
  // ==========================================================

  double _readDouble(
      Map<String, dynamic> frame,
      String key,
      ) {
    final value = frame[key];

    if (value is num) {
      return value.toDouble();
    }

    return double.nan;
  }


  bool _readBool(
      Map<String, dynamic> frame,
      String key,
      ) {
    return (frame[key] as bool?) ?? false;
  }


  double _readDoubleFallback(
      Map<String, dynamic> frame,
      String primaryKey,
      String fallbackKey,
      ) {
    final primary =
    _readDouble(
      frame,
      primaryKey,
    );

    if (!primary.isNaN) {
      return primary;
    }

    return _readDouble(
      frame,
      fallbackKey,
    );
  }


  // ==========================================================
  // 기존 posRight / posLeft 유효성 확인
  // ==========================================================

  bool _isValidEyePosition(
      dynamic value,
      ) {
    if (value is! num) {
      return false;
    }

    final double v =
    value.toDouble();

    return v != -1.0 &&
        !v.isNaN &&
        v >= 0.2 &&
        v <= 0.8;
  }


  // ==========================================================
  // 상세 X값 읽기
  //
  // Android에서 rightIrisX가 있으면 그것 사용
  //
  // 아직 없다면 기존 posRight를 X좌표로 사용
  // ==========================================================

  double _rightX(
      Map<String, dynamic> frame,
      ) {
    final detailed =
    _readDouble(
      frame,
      'rightIrisX',
    );

    if (!detailed.isNaN) {
      return detailed;
    }

    return _readDouble(
      frame,
      'posRight',
    );
  }


  double _leftX(
      Map<String, dynamic> frame,
      ) {
    final detailed =
    _readDouble(
      frame,
      'leftIrisX',
    );

    if (!detailed.isNaN) {
      return detailed;
    }

    return _readDouble(
      frame,
      'posLeft',
    );
  }


  // ==========================================================
  // 프레임 -> 한 순간 값
  // ==========================================================

  PhoriaMoment _momentFromFrame(
      Map<String, dynamic> frame,
      ) {
    return PhoriaMoment(

      // X는 기존 posRight / posLeft로도 fallback
      rightIrisX:
      _rightX(frame),

      // Y는 Android에서 반드시 내려줘야 함
      rightIrisY:
      _readDouble(
        frame,
        'rightIrisY',
      ),

      leftIrisX:
      _leftX(frame),

      leftIrisY:
      _readDouble(
        frame,
        'leftIrisY',
      ),

      rRight:
      _readDoubleFallback(
        frame,
        'rRight',
        'sRight',
      ),

      rLeft:
      _readDoubleFallback(
        frame,
        'rLeft',
        'sLeft',
      ),

      s:
      _readDouble(
        frame,
        'S',
      ),
    );
  }


  // ==========================================================
  // 값별 평균
  //
  // 예전처럼 필드 하나 없다고
  // 프레임 전체를 버리지 않음.
  // ==========================================================

  double _averageValue(
      List<Map<String, dynamic>> frames,
      double Function(Map<String, dynamic>) getter,
      ) {
    final values = <double>[];

    for (final frame in frames) {
      final value =
      getter(frame);

      if (!value.isNaN) {
        values.add(value);
      }
    }

    if (values.isEmpty) {
      return double.nan;
    }

    return values.reduce(
          (a, b) => a + b,
    ) /
        values.length;
  }


  // ==========================================================
  // 여러 프레임 평균 Moment
  // ==========================================================

  PhoriaMoment _averageMoment(
      List<Map<String, dynamic>> frames,
      ) {
    if (frames.isEmpty) {
      return PhoriaMoment.empty();
    }

    return PhoriaMoment(

      rightIrisX:
      _averageValue(
        frames,
            (frame) =>
            _rightX(frame),
      ),

      rightIrisY:
      _averageValue(
        frames,
            (frame) =>
            _readDouble(
              frame,
              'rightIrisY',
            ),
      ),

      leftIrisX:
      _averageValue(
        frames,
            (frame) =>
            _leftX(frame),
      ),

      leftIrisY:
      _averageValue(
        frames,
            (frame) =>
            _readDouble(
              frame,
              'leftIrisY',
            ),
      ),

      rRight:
      _averageValue(
        frames,
            (frame) =>
            _readDoubleFallback(
              frame,
              'rRight',
              'sRight',
            ),
      ),

      rLeft:
      _averageValue(
        frames,
            (frame) =>
            _readDoubleFallback(
              frame,
              'rLeft',
              'sLeft',
            ),
      ),

      s:
      _averageValue(
        frames,
            (frame) =>
            _readDouble(
              frame,
              'S',
            ),
      ),
    );
  }


  // ==========================================================
  // 어느 눈을 가렸는지
  //
  // 5~10초 구간
  // ==========================================================

  void _detectCoveredEye(
      List<dynamic> data,
      ) {
    int rightCoveredCount = 0;
    int leftCoveredCount = 0;

    for (final raw in data) {
      final frame =
      Map<String, dynamic>.from(
        raw,
      );

      final double timeMs =
      _readDouble(
        frame,
        'time',
      );

      if (timeMs < 5000 ||
          timeMs >= 10000) {
        continue;
      }

      final bool rightVisible =
      _readBool(
        frame,
        'isRightVisible',
      );

      final bool leftVisible =
      _readBool(
        frame,
        'isLeftVisible',
      );

      if (!rightVisible &&
          leftVisible) {
        rightCoveredCount++;
      }

      if (!leftVisible &&
          rightVisible) {
        leftCoveredCount++;
      }
    }

    if (rightCoveredCount >
        leftCoveredCount &&
        rightCoveredCount > 0) {

      coveredEye =
      "왼눈";

    } else if (
    leftCoveredCount >
        rightCoveredCount &&
        leftCoveredCount > 0) {

      coveredEye =
      "오른눈";

    } else {

      coveredEye =
      "판별 불가";
    }
  }


  // ==========================================================
  // 실제 가림 제거 순간 찾기
  //
  // 중요:
  //
  // 10초 = "떼세요" 안내 시점
  // 실제 떼는 순간으로 고정하지 않음.
  //
  // 가린 눈이
  //
  // visible false -> true
  //
  // 로 변한 첫 프레임을 사용.
  // ==========================================================

  Map<String, dynamic>?
  _findActualUncoverFrame(
      List<dynamic> data,
      ) {
    if (coveredEye ==
        "판별 불가") {
      return null;
    }


    // --------------------------------------------------------
    // 먼저 10초 직전 구간에서
    // 가린 눈이 실제 false였는지 확인
    // --------------------------------------------------------

    bool previousCoveredVisible =
    false;

    bool hasPreviousState =
    false;


    for (final raw in data) {
      final frame =
      Map<String, dynamic>.from(
        raw,
      );

      final double timeMs =
      _readDouble(
        frame,
        'time',
      );

      // 9초 이후부터 상태를 보면서
      // 10초 이후 false -> true 순간 포착
      if (timeMs < 9000) {
        continue;
      }

      final bool rightVisible =
      _readBool(
        frame,
        'isRightVisible',
      );

      final bool leftVisible =
      _readBool(
        frame,
        'isLeftVisible',
      );

      final bool currentCoveredVisible;

      if (coveredEye ==
          "오른눈") {
        currentCoveredVisible =
            leftVisible;
      } else {
        currentCoveredVisible =
            rightVisible;
      }


      if (!hasPreviousState) {
        previousCoveredVisible =
            currentCoveredVisible;

        hasPreviousState = true;

        continue;
      }


      // 10초가 지난 후에만 uncover 인정
      if (timeMs >= 10000 &&
          previousCoveredVisible ==
              false &&
          currentCoveredVisible ==
              true &&
          rightVisible &&
          leftVisible) {

        actualUncoverTimeSec =
            timeMs / 1000.0;

        return frame;
      }


      previousCoveredVisible =
          currentCoveredVisible;
    }


    // --------------------------------------------------------
    // 백업
    //
    // 프레임 간격 때문에 false->true를 놓친 경우
    // 10초 이후 두 눈이 처음 모두 보이는 프레임 사용
    // --------------------------------------------------------

    for (final raw in data) {
      final frame =
      Map<String, dynamic>.from(
        raw,
      );

      final double timeMs =
      _readDouble(
        frame,
        'time',
      );

      if (timeMs < 10000) {
        continue;
      }

      final bool rightVisible =
      _readBool(
        frame,
        'isRightVisible',
      );

      final bool leftVisible =
      _readBool(
        frame,
        'isLeftVisible',
      );

      if (rightVisible &&
          leftVisible) {

        actualUncoverTimeSec =
            timeMs / 1000.0;

        return frame;
      }
    }


    return null;
  }


  // ==========================================================
  // 3개 순간 분석
  // ==========================================================

  void _analyzeEyePositions(
      List<dynamic> data,
      ) {

    // ========================================================
    // 1. 가린 눈 판별
    // ========================================================

    _detectCoveredEye(
      data,
    );


    // ========================================================
    // 2. 가리기 전
    //
    // 0~5초
    // 양쪽 눈 모두 보이는 프레임 평균
    // ========================================================

    final List<Map<String, dynamic>>
    beforeFrames = [];


    final List<double>
    rightBaselineValues = [];

    final List<double>
    leftBaselineValues = [];


    for (final raw in data) {
      final frame =
      Map<String, dynamic>.from(
        raw,
      );

      final double timeMs =
      _readDouble(
        frame,
        'time',
      );

      if (timeMs < 0 ||
          timeMs >= 5000) {
        continue;
      }

      final bool rightVisible =
      _readBool(
        frame,
        'isRightVisible',
      );

      final bool leftVisible =
      _readBool(
        frame,
        'isLeftVisible',
      );


      final double posRight =
      _readDouble(
        frame,
        'posRight',
      );

      final double posLeft =
      _readDouble(
        frame,
        'posLeft',
      );


      if (rightVisible &&
          _isValidEyePosition(
            posRight,
          )) {
        rightBaselineValues.add(
          posRight,
        );
      }


      if (leftVisible &&
          _isValidEyePosition(
            posLeft,
          )) {
        leftBaselineValues.add(
          posLeft,
        );
      }


      if (rightVisible &&
          leftVisible) {
        beforeFrames.add(
          frame,
        );
      }
    }


    if (rightBaselineValues
        .isNotEmpty) {
      baselineRight =
          rightBaselineValues
              .reduce(
                (a, b) => a + b,
          ) /
              rightBaselineValues
                  .length;
    }


    if (leftBaselineValues
        .isNotEmpty) {
      baselineLeft =
          leftBaselineValues
              .reduce(
                (a, b) => a + b,
          ) /
              leftBaselineValues
                  .length;
    }


    beforeMoment =
        _averageMoment(
          beforeFrames,
        );


    // ========================================================
    // 3. 실제 가림 제거 순간
    // ========================================================

    final uncoverFrame =
    _findActualUncoverFrame(
      data,
    );


    if (uncoverFrame != null) {

      uncoverMoment =
          _momentFromFrame(
            uncoverFrame,
          );


      uncoverRight =
          _readDouble(
            uncoverFrame,
            'posRight',
          );

      uncoverLeft =
          _readDouble(
            uncoverFrame,
            'posLeft',
          );
    }


    // ========================================================
    // 4. 가림 제거 후
    //
    // 실제 uncover +0.5초 ~ +1.0초 평균
    // ========================================================

    if (!actualUncoverTimeSec
        .isNaN) {

      final double startMs =
          actualUncoverTimeSec *
              1000.0 +
              500.0;

      final double endMs =
          actualUncoverTimeSec *
              1000.0 +
              1000.0;


      final List<Map<String, dynamic>>
      afterFrames = [];


      for (final raw in data) {
        final frame =
        Map<String, dynamic>.from(
          raw,
        );

        final double timeMs =
        _readDouble(
          frame,
          'time',
        );

        final bool rightVisible =
        _readBool(
          frame,
          'isRightVisible',
        );

        final bool leftVisible =
        _readBool(
          frame,
          'isLeftVisible',
        );


        if (timeMs >= startMs &&
            timeMs <= endMs &&
            rightVisible &&
            leftVisible) {

          afterFrames.add(
            frame,
          );
        }
      }


      afterMoment =
          _averageMoment(
            afterFrames,
          );
    }


    // ========================================================
    // 5. 기존 변화한 눈
    // ========================================================

    if (coveredEye ==
        "오른눈" &&
        !baselineLeft.isNaN &&
        !uncoverLeft.isNaN) {

      changedEye =
      "오른눈";

      changedBefore =
          baselineLeft;

      changedAfter =
          uncoverLeft;

      changedDelta =
          (changedAfter -
              changedBefore)
              .abs();

    } else if (
    coveredEye ==
        "왼눈" &&
        !baselineRight.isNaN &&
        !uncoverRight.isNaN) {

      changedEye =
      "왼눈";

      changedBefore =
          baselineRight;

      changedAfter =
          uncoverRight;

      changedDelta =
          (changedAfter -
              changedBefore)
              .abs();
    }
  }


  // ==========================================================
  // JSON 파싱
  // ==========================================================

  void _parseData() {
    try {
      final Map<String, dynamic>
      parsed =
      jsonDecode(
        widget.analysisJson,
      );


      // ======================================================
      // 디버깅
      //
      // 실제 Android에서 무슨 값이 오는지 확인 가능
      // ======================================================

      debugPrint(
        "===== PHORIA RAW JSON =====",
      );

      debugPrint(
        widget.analysisJson,
      );


      redS =
          (parsed['redS'] as num?)
              ?.toDouble() ??
              double.nan;


      greenS =
          (parsed['greenS'] as num?)
              ?.toDouble() ??
              double.nan;


      sDelta =
          (parsed['sDelta'] as num?)
              ?.toDouble() ??
              double.nan;


      uncoverTimeSec =
          (parsed['uncoverTimeSec']
          as num?)
              ?.toDouble() ??
              double.nan;


      final String?
      statusFromNative =
      parsed['statusText']
      as String?;


      if (statusFromNative != null &&
          statusFromNative.isNotEmpty) {

        statusText =
            statusFromNative;

      } else {

        if (sDelta.isNaN) {

          statusText =
          "측정 실패";

        } else if (
        sDelta <= 1.139) {

          statusText =
          "정상";

        } else if (
        sDelta >= 1.333) {

          statusText =
          "사위 의심";

        } else {

          statusText =
          "사위 위험";
        }
      }


      if (statusText ==
          "정상") {

        statusColor =
            Colors.green;

      } else if (
      statusText ==
          "사위 의심") {

        statusColor =
            Colors.redAccent;

      } else if (
      statusText ==
          "사위 위험") {

        statusColor =
            Colors.deepOrange;

      } else {

        statusColor =
            Colors.grey;
      }


      capturedImagePath =
      parsed['capturedImagePath']
      as String?;


      if (capturedImagePath !=
          null &&
          capturedImagePath!
              .isEmpty) {

        capturedImagePath =
        null;
      }


      final List<dynamic> data =
          parsed['data'] ?? [];

      _hasIrisYData = data.any((raw) {
        if (raw is! Map) {
          return false;
        }

        return raw.containsKey('rightIrisY') ||
            raw.containsKey('leftIrisY');
      });


      // 디버깅
      if (data.isNotEmpty) {
        debugPrint(
          "===== FIRST PHORIA FRAME =====",
        );

        debugPrint(
          data.first.toString(),
        );
      }


      if (data.isEmpty) {
        setState(() {});
        return;
      }


      // 세 순간 분석
      _analyzeEyePositions(
        data,
      );


      // ======================================================
      // 기존 그래프
      // ======================================================

      chartData.clear();


      for (int i = 0;
      i < data.length;
      i++) {

        double timeSec =
            (data[i]['time']
            as num)
                .toDouble() /
                1000.0;


        double posRight =
            (data[i]['posRight']
            as num?)
                ?.toDouble() ??
                -1.0;


        double posLeft =
            (data[i]['posLeft']
            as num?)
                ?.toDouble() ??
                -1.0;


        bool isRightVisible =
            (data[i][
            'isRightVisible']
            as bool?) ??
                false;


        bool isLeftVisible =
            (data[i][
            'isLeftVisible']
            as bool?) ??
                false;


        if (!isRightVisible ||
            posRight ==
                -1.0 ||
            posRight <
                0.2 ||
            posRight >
                0.8) {

          posRight =
              double.nan;
        }


        if (!isLeftVisible ||
            posLeft ==
                -1.0 ||
            posLeft <
                0.2 ||
            posLeft >
                0.8) {

          posLeft =
              double.nan;
        }


        if (chartData
            .isNotEmpty) {

          double prevTime =
              chartData
                  .last
                  .time;


          if (timeSec -
              prevTime >
              0.25) {

            chartData.add(
              ChartData(
                prevTime +
                    0.1,
                double.nan,
                double.nan,
              ),
            );
          }
        }


        chartData.add(
          ChartData(
            timeSec,
            posRight,
            posLeft,
          ),
        );
      }


      setState(() {});
    } catch (e) {

      debugPrint(
        "파싱 에러: $e",
      );

      statusText =
      "오류 발생";

      statusColor =
          Colors.grey;

      setState(() {});
    }
  }


  // ==========================================================
  // 저장
  // ==========================================================

  Future<void>
  _saveResultAndFinish() async {

    setState(() {
      _isSaving = true;
    });


    try {
      final user =
          FirebaseAuth
              .instance
              .currentUser;


      if (user == null) {
        throw Exception(
          "로그인된 사용자가 없습니다.",
        );
      }


      String? downloadUrl;


      if (capturedImagePath !=
          null &&
          File(
            capturedImagePath!,
          ).existsSync()) {

        final file =
        File(
          capturedImagePath!,
        );


        final fileName =
            'phoria_${DateTime.now().millisecondsSinceEpoch}.jpg';


        final storageRef =
        FirebaseStorage
            .instance
            .ref()
            .child('users')
            .child(user.uid)
            .child(
          'phoria_images',
        )
            .child(
          fileName,
        );


        await storageRef
            .putFile(file);


        downloadUrl =
        await storageRef
            .getDownloadURL();
      }


      await FirebaseFirestore
          .instance
          .collection(
        'users',
      )
          .doc(
        user.uid,
      )
          .collection(
        'phoria_results',
      )
          .add({

        // 기존
        'redS': redS,

        'greenS': greenS,

        'sDelta': sDelta,

        'uncoverTimeSec':
        uncoverTimeSec,

        'actualUncoverTimeSec':
        actualUncoverTimeSec,

        'statusText':
        statusText,

        'imageUrl':
        downloadUrl,


        // 가린 눈
        'coveredEye':
        coveredEye,


        // ----------------------------------------------------
        // 가리기 전
        // ----------------------------------------------------

        'beforeRightX':
        beforeMoment
            .rightIrisX,

        'beforeRightY':
        beforeMoment
            .rightIrisY,

        'beforeLeftX':
        beforeMoment
            .leftIrisX,

        'beforeLeftY':
        beforeMoment
            .leftIrisY,

        'beforeRRight':
        beforeMoment
            .rRight,

        'beforeRLeft':
        beforeMoment
            .rLeft,

        'beforeS':
        beforeMoment.s,


        // ----------------------------------------------------
        // 실제 제거 순간
        // ----------------------------------------------------

        'uncoverRightX':
        uncoverMoment
            .rightIrisX,

        'uncoverRightY':
        uncoverMoment
            .rightIrisY,

        'uncoverLeftX':
        uncoverMoment
            .leftIrisX,

        'uncoverLeftY':
        uncoverMoment
            .leftIrisY,

        'uncoverRRight':
        uncoverMoment
            .rRight,

        'uncoverRLeft':
        uncoverMoment
            .rLeft,

        'uncoverS':
        uncoverMoment.s,


        // ----------------------------------------------------
        // 제거 후
        // ----------------------------------------------------

        'afterRightX':
        afterMoment
            .rightIrisX,

        'afterRightY':
        afterMoment
            .rightIrisY,

        'afterLeftX':
        afterMoment
            .leftIrisX,

        'afterLeftY':
        afterMoment
            .leftIrisY,

        'afterRRight':
        afterMoment
            .rRight,

        'afterRLeft':
        afterMoment
            .rLeft,

        'afterS':
        afterMoment.s,


        'createdAt':
        FieldValue
            .serverTimestamp(),
      });


      if (mounted) {

        Navigator
            .pushAndRemoveUntil(
          context,

          MaterialPageRoute(
            builder:
                (context) =>
            const HomePage(),
          ),

              (route) => false,
        );
      }

    } catch (e) {

      debugPrint(
        "저장 에러: $e",
      );


      if (mounted) {
        ScaffoldMessenger
            .of(context)
            .showSnackBar(

          SnackBar(
            content: Text(
              '결과 저장 중 오류가 발생했습니다: $e',
            ),
          ),
        );
      }

    } finally {

      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }


  // ==========================================================
  // 전체 화면
  // ==========================================================

  @override
  Widget build(
      BuildContext context,
      ) {
    return Scaffold(

      backgroundColor:
      const Color(
        0xFFB8C7CE,
      ),


      appBar: AppBar(
        title:
        const Text(
          '사위 측정 결과',
          style: TextStyle(
            color:
            Colors.black,
          ),
        ),

        backgroundColor:
        Colors.transparent,

        elevation: 0,

        iconTheme:
        const IconThemeData(
          color:
          Colors.black,
        ),
      ),


      body: chartData.isEmpty
          ? const Center(
        child:
        Text(
          "데이터가 없습니다.",
        ),
      )

          : SingleChildScrollView(
        child: Padding(
          padding:
          const EdgeInsets.all(
            20.0,
          ),

          child: Column(
            children: [

              // 기존 사진/S/판정
              _buildResultCard(),

              const SizedBox(
                height: 20,
              ),

              // 추가
              _buildEyeCoordinateCard(),

              const SizedBox(
                height: 20,
              ),

              // 기존 그래프
              _buildGraphCard(),

              const SizedBox(
                height: 20,
              ),

              // 기존 추천
              _buildRecommendationCard(),
            ],
          ),
        ),
      ),


      bottomNavigationBar:
      Padding(
        padding:
        const EdgeInsets.all(
          20.0,
        ),

        child: Column(
          mainAxisSize:
          MainAxisSize.min,

          children: [

            TextButton(
              onPressed: () =>
                  Navigator.pop(
                    context,
                  ),
              child:
              const Text(
                '재촬영',
                style:
                TextStyle(
                  color:
                  Colors.black54,
                  fontSize:
                  16,
                ),
              ),
            ),


            const SizedBox(
              height: 10,
            ),


            SizedBox(
              width:
              double.infinity,
              height: 50,

              child:
              ElevatedButton(
                onPressed:
                _isSaving
                    ? null
                    : _saveResultAndFinish,

                style:
                ElevatedButton.styleFrom(
                  backgroundColor:
                  const Color(
                    0xFF7EA4BC,
                  ),
                  shape:
                  RoundedRectangleBorder(
                    borderRadius:
                    BorderRadius.circular(
                      12,
                    ),
                  ),
                ),

                child: _isSaving
                    ? const SizedBox(
                  width: 24,
                  height: 24,
                  child:
                  CircularProgressIndicator(
                    color:
                    Colors.white,
                    strokeWidth:
                    2,
                  ),
                )

                    : const Text(
                  '확인 및 저장',
                  style:
                  TextStyle(
                    fontSize:
                    18,
                    fontWeight:
                    FontWeight.bold,
                    color:
                    Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  // ==========================================================
  // 기존 결과 카드
  // 사진 유지
  // ==========================================================

  Widget _buildResultCard() {

    String redSText =
    redS.isNaN
        ? "-"
        : redS
        .toStringAsFixed(
      3,
    );


    String greenSText =
    greenS.isNaN
        ? "-"
        : greenS
        .toStringAsFixed(
      3,
    );


    String deltaText =
    sDelta.isNaN
        ? "-"
        : sDelta
        .toStringAsFixed(
      3,
    );


    return Container(
      padding:
      const EdgeInsets.all(
        20,
      ),

      decoration:
      BoxDecoration(
        color:
        const Color(
          0xFFF2F2F2,
        ),
        borderRadius:
        BorderRadius.circular(
          20,
        ),
      ),

      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [

          // ==================================================
          // 기존 사진
          // ==================================================

          if (capturedImagePath !=
              null) ...[

            Center(
              child: ClipRRect(
                borderRadius:
                BorderRadius.circular(
                  12,
                ),

                child:
                Transform.flip(
                  flipX: true,

                  child:
                  Image.file(
                    File(
                      capturedImagePath!,
                    ),

                    height: 120,

                    width:
                    double.infinity,

                    fit:
                    BoxFit.contain,

                    errorBuilder:
                        (
                        context,
                        error,
                        stackTrace,
                        ) =>
                        Container(
                          height: 120,

                          width:
                          double.infinity,

                          color:
                          Colors
                              .grey
                              .shade300,

                          child:
                          const Center(
                            child:
                            Text(
                              "이미지 로드 실패",
                            ),
                          ),
                        ),
                  ),
                ),
              ),
            ),

            const SizedBox(
              height: 20,
            ),
          ],


          const Text(
            "S값 기반 사위 판별",
            style:
            TextStyle(
              fontSize: 14,
              color:
              Colors.black54,
            ),
          ),


          const SizedBox(
            height: 8,
          ),


          Row(
            children: [
              Expanded(
                child:
                _metricTile(
                  title:
                  "가리기 전 S",
                  value:
                  redSText,
                  sub:
                  "0~5초",
                ),
              ),

              const SizedBox(
                width: 10,
              ),

              Expanded(
                child:
                _metricTile(
                  title:
                  "S (가림 제거 순간)",
                  value:
                  greenSText,
                  sub:
                  "uncover",
                ),
              ),
            ],
          ),


          const SizedBox(
            height: 10,
          ),


          _metricTile(
            title:
            "변화 S(비율)",
            value:
            deltaText,
            sub:
            "max(green/red, red/green)",
            fullWidth:
            true,
          ),


          const Divider(
            height: 30,
            thickness: 1,
          ),


          Text(
            statusText,

            style:
            TextStyle(
              fontSize: 24,
              fontWeight:
              FontWeight.bold,
              color:
              statusColor,
            ),
          ),


          const SizedBox(
            height: 6,
          ),


          Text(
            actualUncoverTimeSec
                .isNaN

                ? "가림 제거 순간을 인식하지 못했습니다."

                : "실제 가림 제거 순간: "
                "${actualUncoverTimeSec.toStringAsFixed(3)}초",

            style:
            const TextStyle(
              fontSize: 12,
              color:
              Colors.black54,
            ),
          ),


          const SizedBox(
            height: 10,
          ),


          Container(
            padding:
            const EdgeInsets.all(
              12,
            ),

            decoration:
            BoxDecoration(
              color:
              Colors.white,
              borderRadius:
              BorderRadius.circular(
                10,
              ),
            ),

            child:
            const Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [

                Text(
                  "정상: 변화 S ≤ 1.139",
                  style:
                  TextStyle(
                    fontSize: 12,
                    color:
                    Colors.green,
                  ),
                ),

                SizedBox(
                  height: 4,
                ),

                Text(
                  "사위 위험: 1.140 ~ 1.332 (주의 요망)",
                  style:
                  TextStyle(
                    fontSize: 12,
                    color:
                    Colors.deepOrange,
                  ),
                ),

                SizedBox(
                  height: 4,
                ),

                Text(
                  "사위 의심: 변화 S ≥ 1.333",
                  style:
                  TextStyle(
                    fontSize: 12,
                    color:
                    Colors.redAccent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  // ==========================================================
  // 정규화 좌표 카드
  // ==========================================================

  Widget _buildEyeCoordinateCard() {

    String f(
        double value,
        ) {
      if (value.isNaN) {
        return "-";
      }

      return value
          .toStringAsFixed(
        4,
      );
    }


    String point(
        double x,
        double y,
        ) {

      // X만 존재하는 경우도 표시
      if (!x.isNaN &&
          y.isNaN) {

        return "(${x.toStringAsFixed(4)}, -)";
      }


      if (x.isNaN &&
          !y.isNaN) {

        return "(-, ${y.toStringAsFixed(4)})";
      }


      if (x.isNaN &&
          y.isNaN) {

        return "(-, -)";
      }


      return
        "(${x.toStringAsFixed(4)}, "
            "${y.toStringAsFixed(4)})";
    }


    Widget momentCard(
        String title,
        PhoriaMoment moment, {
          String? subtitle,
        }) {

      return Container(
        width:
        double.infinity,

        padding:
        const EdgeInsets.all(
          14,
        ),

        decoration:
        BoxDecoration(
          color:
          Colors.white,

          borderRadius:
          BorderRadius.circular(
            12,
          ),
        ),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,

          children: [

            Text(
              title,

              style:
              const TextStyle(
                fontSize:
                15,
                fontWeight:
                FontWeight.bold,
              ),
            ),


            if (subtitle !=
                null) ...[

              const SizedBox(
                height: 4,
              ),

              Text(
                subtitle,

                style:
                const TextStyle(
                  fontSize:
                  11,

                  color:
                  Colors.black54,
                ),
              ),
            ],


            const SizedBox(
              height: 12,
            ),


            const Text(
              "우안",

              style:
              TextStyle(
                fontWeight:
                FontWeight.bold,
              ),
            ),


            Text(
              "홍채 = ${point(
                moment.leftIrisX,
                moment.leftIrisY,
              )}",
            ),


            Text(
              "rR = ${f(moment.rLeft)}",
            ),


            const SizedBox(
              height: 10,
            ),


            const Text(
              "좌안",

              style:
              TextStyle(
                fontWeight:
                FontWeight.bold,
              ),
            ),


            Text(
              "홍채 = ${point(
                moment.rightIrisX,
                moment.rightIrisY,
              )}",
            ),


            Text(
              "rL = ${f(moment.rRight)}",
            ),


            const Divider(
              height: 25,
            ),


            Text(
              "S = ${f(moment.s)}",

              style:
              const TextStyle(
                fontSize:
                18,

                fontWeight:
                FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }


    return Container(
      width:
      double.infinity,

      padding:
      const EdgeInsets.all(
        20,
      ),

      decoration:
      BoxDecoration(
        color:
        const Color(
          0xFFF2F2F2,
        ),

        borderRadius:
        BorderRadius.circular(
          20,
        ),
      ),

      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [

          const Text(
            "정규화 홍채 좌표",

            style:
            TextStyle(
              fontSize:
              18,

              fontWeight:
              FontWeight.bold,
            ),
          ),


          const SizedBox(
            height: 5,
          ),


          const Text(
            "사시와 동일하게 "
                "안각=(0,0), 외각=(1,0) 기준",

            style:
            TextStyle(
              fontSize: 12,

              color:
              Colors.black54,
            ),
          ),


          const SizedBox(
            height: 8,
          ),


          Text(
            "가린 눈: $coveredEye",

            style:
            const TextStyle(
              fontWeight:
              FontWeight.bold,

              color:
              Colors.deepOrange,
            ),
          ),


          const SizedBox(
            height: 15,
          ),

          if (!_hasIrisYData) ...[

            const Text(
              "분석 JSON에 홍채 Y 좌표가 없습니다. 앱을 완전히 재빌드/재설치해야 합니다.",

              style:
              TextStyle(
                fontSize:
                12,

                fontWeight:
                FontWeight.bold,

                color:
                Colors.redAccent,
              ),
            ),


            const SizedBox(
              height: 12,
            ),
          ],


          momentCard(
            "① 가리기 전",
            beforeMoment,
            subtitle:
            "0~5초 유효 프레임 평균",
          ),


          const SizedBox(
            height: 12,
          ),


          momentCard(
            "② 실제 가림 제거 순간",
            uncoverMoment,

            subtitle:
            actualUncoverTimeSec
                .isNaN
                ? "검출 실패"
                : "${actualUncoverTimeSec.toStringAsFixed(3)}초",
          ),


          const SizedBox(
            height: 12,
          ),


          momentCard(
            "③ 가림 제거 후",
            afterMoment,

            subtitle:
            "실제 가림 제거 후 0.5~1.0초 평균",
          ),
        ],
      ),
    );
  }


  // ==========================================================
  // 기존 metric
  // ==========================================================

  Widget _metricTile({
    required String title,
    required String value,
    required String sub,
    bool fullWidth = false,
  }) {

    final tile =
    Container(
      padding:
      const EdgeInsets.all(
        14,
      ),

      decoration:
      BoxDecoration(
        color:
        Colors.white,

        borderRadius:
        BorderRadius.circular(
          14,
        ),
      ),

      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [

          Text(
            title,

            style:
            const TextStyle(
              fontSize: 12,

              color:
              Colors.black54,
            ),
          ),

          const SizedBox(
            height: 6,
          ),

          Text(
            value,

            style:
            const TextStyle(
              fontSize: 20,

              fontWeight:
              FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          Text(
            sub,

            style:
            const TextStyle(
              fontSize: 11,

              color:
              Colors.black45,
            ),
          ),
        ],
      ),
    );


    if (!fullWidth) {
      return tile;
    }


    return SizedBox(
      width:
      double.infinity,

      child:
      tile,
    );
  }


  // ==========================================================
  // 기존 그래프
  // ==========================================================

  Widget _buildGraphCard() {

    return Container(
      padding:
      const EdgeInsets.all(
        16,
      ),

      decoration:
      BoxDecoration(
        color:
        const Color(
          0xFFF2F2F2,
        ),

        borderRadius:
        BorderRadius.circular(
          20,
        ),
      ),

      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [

          Row(
            mainAxisAlignment:
            MainAxisAlignment
                .spaceBetween,

            children: [

              const Text(
                "안각-홍채 위치 추적",

                style:
                TextStyle(
                  fontSize:
                  16,

                  color:
                  Colors.black54,
                ),
              ),

              Text(
                "※ 0.5가 정중앙",

                style:
                TextStyle(
                  fontSize:
                  12,

                  color:
                  Colors
                      .grey
                      .shade500,
                ),
              ),
            ],
          ),


          const SizedBox(
            height: 10,
          ),


          SizedBox(
            height: 250,

            child:
            SfCartesianChart(

              legend:
              Legend(
                isVisible:
                true,

                position:
                LegendPosition.bottom,
              ),

              tooltipBehavior:
              _tooltipBehavior,

              zoomPanBehavior:
              _zoomPanBehavior,

              primaryXAxis:
              NumericAxis(
                title:
                AxisTitle(
                  text:
                  '시간 (초)',

                  textStyle:
                  const TextStyle(
                    fontSize:
                    10,
                  ),
                ),

                majorGridLines:
                const MajorGridLines(
                  width: 0,
                ),
              ),

              primaryYAxis:
              NumericAxis(
                minimum: 0.2,

                maximum: 0.8,

                axisLine:
                const AxisLine(
                  width: 0,
                ),
              ),

              series:
              <CartesianSeries>[

                LineSeries<
                    ChartData,
                    double>(

                  name:
                  '우안',

                  dataSource:
                  chartData,

                  xValueMapper:
                      (
                      ChartData data,
                      _,
                      ) =>
                  data.time,

                  yValueMapper:
                      (
                      ChartData data,
                      _,
                      ) =>
                  data.posLeft,

                  color:
                  Colors.redAccent,

                  width: 2,

                  markerSettings:
                  const MarkerSettings(
                    isVisible:
                    true,

                    shape:
                    DataMarkerType.circle,

                    height:
                    4,

                    width:
                    4,
                  ),

                  emptyPointSettings:
                  const EmptyPointSettings(
                    mode:
                    EmptyPointMode.gap,
                  ),
                ),


                LineSeries<
                    ChartData,
                    double>(

                  name:
                  '좌안',

                  dataSource:
                  chartData,

                  xValueMapper:
                      (
                      ChartData data,
                      _,
                      ) =>
                  data.time,

                  yValueMapper:
                      (
                      ChartData data,
                      _,
                      ) =>
                  data.posRight,

                  color:
                  Colors.blueAccent,

                  width: 2,

                  markerSettings:
                  const MarkerSettings(
                    isVisible:
                    true,

                    shape:
                    DataMarkerType.circle,

                    height:
                    4,

                    width:
                    4,
                  ),

                  emptyPointSettings:
                  const EmptyPointSettings(
                    mode:
                    EmptyPointMode.gap,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  // ==========================================================
  // 기존 추천
  // ==========================================================

  Widget _buildRecommendationCard() {

    String title = "";

    String description = "";


    if (statusText ==
        "정상") {

      title =
      "눈 건강 관리";

      description =
      "양쪽 눈의 정렬 상태가 안정적입니다. "
          "스마트폰 사용 중간중간 먼 곳을 바라보며 "
          "눈의 피로를 풀어주세요.";

    } else if (
    statusText ==
        "사위 의심" ||
        statusText ==
            "사위 위험") {

      title =
      "초점 융합 훈련 (폭주 훈련)";

      description =
      "가림을 뗀 직후 초점 융합이 흔들리는 양상이 감지되었습니다. "
          "연필을 코끝으로 천천히 당겨보며 "
          "두 눈의 초점을 모으는 훈련이 도움이 될 수 있습니다.";

    } else {

      title =
      "재측정 권장";

      description =
      "가림 제거 순간을 명확히 인식하지 못했습니다. "
          "불투명한 물건으로 눈을 확실히 가린 후 "
          "완전히 떼어주세요.";
    }


    return Container(
      width:
      double.infinity,

      padding:
      const EdgeInsets.all(
        20,
      ),

      decoration:
      BoxDecoration(
        color:
        const Color(
          0xFFF2F2F2,
        ),

        borderRadius:
        BorderRadius.circular(
          20,
        ),
      ),

      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [

          const Text(
            "콘텐츠 추천",

            style:
            TextStyle(
              fontSize: 16,

              color:
              Colors.black54,
            ),
          ),


          const SizedBox(
            height: 15,
          ),


          Text(
            title,

            style:
            const TextStyle(
              fontSize: 22,

              fontWeight:
              FontWeight.bold,
            ),
          ),


          const Divider(
            height: 30,

            thickness: 1,
          ),


          Text(
            description,

            style:
            const TextStyle(
              fontSize: 14,

              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
