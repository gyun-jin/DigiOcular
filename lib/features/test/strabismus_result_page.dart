import 'dart:convert';
import 'dart:io';
import 'dart:math' as math; //  정규화 추가
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../home/home_page.dart';


// ============================================================
// 정규화 추가
//
// 한쪽 눈의 정규화 결과
//
// inner = 안각
// outer = 외각
// iris  = 홍채 중심
//
// 정규화 후
// 안각 = (0, 0)
// 외각 = (1, 0)
// 홍채 = (상대 X, 상대 Y)
// ============================================================

class NormalizedEyeResult {
final Offset inner;
final Offset outer;
final Offset iris;

const NormalizedEyeResult({
required this.inner,
required this.outer,
required this.iris,
});
}


class StrabismusResultPage extends StatelessWidget {
final String imagePath;
final String analysisJson;

const StrabismusResultPage({
Key? key,
required this.imagePath,
required this.analysisJson,
}) : super(key: key);


// ============================================================
// 정규화 추가
//
// Kotlin에서 넘어온 points는
//
// x = 0~1
// y = 0~1
//
// 범위의 이미지 정규화 좌표이므로
// 실제 이미지 픽셀 좌표로 변환합니다.
// ============================================================

Map<String, Offset> _getPixelPoints(
List<dynamic> pointsData,
ui.Image image,
) {
final Map<String, Offset> result = {};

for (final point in pointsData) {
final String type = point['type'];

final double x =
(point['x'] as num).toDouble() * image.width;

final double y =
(point['y'] as num).toDouble() * image.height;

result[type] = Offset(x, y);
}

return result;
}


// ============================================================
// 정규화 추가
//
// 한쪽 눈의
//
// 안각
// 외각
// 홍채
//
// 좌표를 입력받아 새로운 눈 좌표계를 만듭니다.
//
//
// 원본
//
//          iris
//           ●
//
// inner ●-------------● outer
//
//
// 정규화 후
//
// (0,0)                         (1,0)
// inner ●-------------------------● outer
//                  ● iris
//
//
// 이렇게 하면 사람마다
//
// - 눈 크기
// - 얼굴 크기
// - 카메라 거리
// - 이미지 해상도
//
// 가 달라도 같은 기준으로 비교할 수 있습니다.
// ============================================================

NormalizedEyeResult? _normalizeEye({
required Offset? inner,
required Offset? outer,
required Offset? iris,
}) {
if (inner == null ||
outer == null ||
iris == null) {
return null;
}

// 안각 -> 외각 벡터
final double vx = outer.dx - inner.dx;
final double vy = outer.dy - inner.dy;

// 안각-외각 거리
final double eyeLength =
math.sqrt(vx * vx + vy * vy);

if (eyeLength == 0) {
return null;
}

// 안각 -> 외각 방향의 단위 벡터
final double ux = vx / eyeLength;
final double uy = vy / eyeLength;

// 눈 축에 수직인 단위 벡터
final double perpendicularX = -uy;
final double perpendicularY = ux;

// 안각 -> 홍채 벡터
final double irisDx = iris.dx - inner.dx;
final double irisDy = iris.dy - inner.dy;


// ----------------------------------------------------------
// 홍채의 정규화 X좌표
//
// 안각 = 0
// 외각 = 1
//
// 홍채가 눈 가로축의 어디쯤 있는지
// ----------------------------------------------------------

final double normalizedIrisX =
(irisDx * ux + irisDy * uy) /
eyeLength;


// ----------------------------------------------------------
// 홍채의 정규화 Y좌표
//
// 안각-외각 선에서
// 홍채가 위/아래로 얼마나 떨어졌는지
//
// 역시 눈 전체 길이로 나눠서 정규화
// ----------------------------------------------------------

final double normalizedIrisY =
(
irisDx * perpendicularX +
irisDy * perpendicularY
) /
eyeLength;


return NormalizedEyeResult(
inner: const Offset(0, 0),
outer: const Offset(1, 0),

iris: Offset(
normalizedIrisX,
normalizedIrisY,
),
);
}


@override
Widget build(BuildContext context) {
final Map<String, dynamic> resultData =
jsonDecode(analysisJson);

// 안전하게 double로 변환
final double sRight =
(resultData['sRight'] as num).toDouble();

final double sLeft =
(resultData['sLeft'] as num).toDouble();

final double sValue =
(resultData['S'] as num?)?.toDouble() ?? 0.0;

// 코틀린에서 보내주는 상태 텍스트
final String statusText =
resultData['statusText'] ?? "측정 불가";


// 상태별 색상 지정
Color statusColor;

if (statusText == "정상") {
statusColor = Colors.green;
} else if (statusText == "사시 위험") {
statusColor = Colors.orange;
} else {
statusColor = Colors.redAccent;
}


return Scaffold(
backgroundColor:
const Color(0xFFB8C7CE),

appBar: AppBar(
title: const Text(
'사시 측정 결과',
style: TextStyle(
color: Colors.black,
),
),

backgroundColor:
Colors.transparent,

elevation: 0,

iconTheme:
const IconThemeData(
color: Colors.black,
),
),

body: SingleChildScrollView(
child: Padding(
padding:
const EdgeInsets.all(20.0),

child: Column(
children: [

_buildResultCard(
context,
resultData,
sLeft,
sRight,
sValue,
statusText,
statusColor,
),

const SizedBox(height: 20),

_buildRecommendationCard(
statusText,
),
],
),
),
),

bottomNavigationBar: Padding(
padding:
const EdgeInsets.all(20.0),

child: Column(
mainAxisSize:
MainAxisSize.min,

children: [

TextButton(
onPressed: () =>
Navigator.pop(context),

child: const Text(
'재촬영',
style: TextStyle(
color: Colors.black54,
fontSize: 16,
),
),
),

const SizedBox(height: 10),

SizedBox(
width: double.infinity,
height: 50,

child: ElevatedButton(
onPressed: () {

Navigator
    .pushAndRemoveUntil(
context,

MaterialPageRoute(
builder: (context) =>
const HomePage(),
),

(route) => false,
);
},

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

child: const Text(
'확인',

style: TextStyle(
fontSize: 18,
fontWeight:
FontWeight.bold,
color: Colors.white,
),
),
),
),
],
),
),
);
}


Widget _buildResultCard(
BuildContext context,
Map<String, dynamic> resultData,
double sLeft,
double sRight,
double sValue,
String status,
Color color,
) {

return Container(
padding: const EdgeInsets.all(20),

decoration: BoxDecoration(
color:
const Color(0xFFF2F2F2),

borderRadius:
BorderRadius.circular(20),
),

child: Column(
crossAxisAlignment:
CrossAxisAlignment.start,

children: [

// ====================================================
// 이미지 + 점 + 정규화 좌표 계산
// ====================================================

FutureBuilder<ui.Image>(
future: _loadImage(
imagePath,
),

builder: (
context,
snapshot,
) {

if (snapshot.hasData) {

final ui.Image image =
snapshot.data!;

final cropRect =
resultData['cropRect'];

final List<dynamic>
pointsData =
resultData['points'];


final double cropW =
(cropRect['right']
as num)
    .toDouble() -
(cropRect['left']
as num)
    .toDouble();

final double cropH =
(cropRect['bottom']
as num)
    .toDouble() -
(cropRect['top']
as num)
    .toDouble();

final double imageRatio =
(cropW *
image.width) /
(cropH *
image.height);


// ==============================================
// ⭐ 정규화 추가
//
// point 데이터를 실제 이미지 픽셀 좌표로 변환
// ==============================================

final Map<String, Offset>
pixelPoints =
_getPixelPoints(
pointsData,
image,
);


// ==============================================
// ⭐ 현재 기존 코드의 좌/우 매핑을 그대로 사용
//
// 기존 Painter에서는
//
// R_INNER / R_OUTER / R_IRIS
// -> L1 / L2
//
// L_INNER / L_OUTER / L_IRIS
// -> R1 / R2
//
// 로 사용하고 있으므로 동일하게 유지
// ==============================================

final NormalizedEyeResult?
leftNormalized =
_normalizeEye(

inner:
pixelPoints[
'R_INNER'],

outer:
pixelPoints[
'R_OUTER'],

iris:
pixelPoints[
'R_IRIS'],
);


final NormalizedEyeResult?
rightNormalized =
_normalizeEye(

inner:
pixelPoints[
'L_INNER'],

outer:
pixelPoints[
'L_OUTER'],

iris:
pixelPoints[
'L_IRIS'],
);


return Column(
crossAxisAlignment:
CrossAxisAlignment.start,

children: [

// ==========================================
// 기존 이미지
// ==========================================

ClipRRect(
borderRadius:
BorderRadius.circular(
12,
),

child: AspectRatio(
aspectRatio:
imageRatio,

child: CustomPaint(
painter:
EyeCropperPainter(
image: image,
cropRectData:
cropRect,
pointsData:
pointsData,
),
),
),
),


// ==========================================
// ⭐ 정규화 좌표 출력
// ==========================================

const SizedBox(
height: 20,
),

_buildNormalizedResult(
leftNormalized,
rightNormalized,
),
],
);
}

return const Center(
child:
CircularProgressIndicator(),
);
},
),


const SizedBox(height: 20),


// ====================================================
// 기존 비율 출력
// ====================================================

const Text(
"비율 상세 (L1/L2, R1/R2)",

style: TextStyle(
fontSize: 14,
color: Colors.black54,
),
),

const SizedBox(height: 5),

Row(
mainAxisAlignment:
MainAxisAlignment
    .spaceBetween,

crossAxisAlignment:
CrossAxisAlignment.end,

children: [

Column(
crossAxisAlignment:
CrossAxisAlignment.start,

children: [

Text(
"왼쪽 비율 = ${sLeft.toStringAsFixed(4)}",

style:
const TextStyle(
fontSize: 14,
),
),

const SizedBox(
height: 4,
),

Text(
"오른쪽 비율 = ${sRight.toStringAsFixed(4)}",

style:
const TextStyle(
fontSize: 14,
),
),

const SizedBox(
height: 8,
),

Text(
"최종 S값 = ${sValue.toStringAsFixed(4)}",

style:
const TextStyle(
fontSize: 18,
fontWeight:
FontWeight.bold,
),
),
],
),

const Column(
crossAxisAlignment:
CrossAxisAlignment.end,

children: [

Text(
"정상: ~ 1.139",

style: TextStyle(
fontSize: 12,
color: Colors.green,
),
),

Text(
"위험: 1.140 ~ 1.332",

style: TextStyle(
fontSize: 12,
color: Colors.orange,
),
),

Text(
"사시: 1.333 ~",

style: TextStyle(
fontSize: 12,
color:
Colors.redAccent,
),
),
],
)
],
),

const Divider(
height: 30,
thickness: 1,
),

Text(
status,

style: TextStyle(
fontSize: 24,
fontWeight:
FontWeight.bold,
color: color,
),
),
],
),
);
}


// ============================================================
// ⭐ 정규화 추가
//
// 결과 화면에
//
// 왼쪽:
// 안각 (0,0)
// 외각 (1,0)
// 홍채 (x,y)
//
// 오른쪽:
// 안각 (0,0)
// 외각 (1,0)
// 홍채 (x,y)
//
// 를 출력합니다.
// ============================================================

Widget _buildNormalizedResult(
NormalizedEyeResult? left,
NormalizedEyeResult? right,
) {

if (left == null ||
right == null) {

return const Text(
'정규화 좌표를 계산할 수 없습니다.',

style: TextStyle(
color: Colors.redAccent,
),
);
}


String pointString(
Offset point,
) {
return
'(${point.dx.toStringAsFixed(4)}, '
'${point.dy.toStringAsFixed(4)})';
}


// 두 눈의 상대적인 홍채 X위치 차이
final double irisXDifference =
(
left.iris.dx -
right.iris.dx
).abs();


return Container(
width: double.infinity,

padding:
const EdgeInsets.all(15),

decoration: BoxDecoration(
color: Colors.white,

borderRadius:
BorderRadius.circular(12),
),

child: Column(
crossAxisAlignment:
CrossAxisAlignment.start,

children: [

const Text(
'정규화 눈 좌표',

style: TextStyle(
fontSize: 16,
fontWeight:
FontWeight.bold,
),
),

const SizedBox(height: 5),

const Text(
'안각=(0,0), 외각=(1,0)을 기준으로 변환',

style: TextStyle(
fontSize: 12,
color: Colors.black54,
),
),

const Divider(
height: 25,
),


// 왼쪽 눈
const Text(
'왼쪽 눈',

style: TextStyle(
fontSize: 14,
fontWeight:
FontWeight.bold,
),
),

const SizedBox(height: 5),

Text(
'안각 = ${pointString(left.inner)}',
),

Text(
'외각 = ${pointString(left.outer)}',
),

Text(
'홍채 = ${pointString(left.iris)}',

style: const TextStyle(
color:
Color(0xFF00897B),

fontWeight:
FontWeight.bold,
),
),


const SizedBox(height: 15),


// 오른쪽 눈
const Text(
'오른쪽 눈',

style: TextStyle(
fontSize: 14,
fontWeight:
FontWeight.bold,
),
),

const SizedBox(height: 5),

Text(
'안각 = ${pointString(right.inner)}',
),

Text(
'외각 = ${pointString(right.outer)}',
),

Text(
'홍채 = ${pointString(right.iris)}',

style: const TextStyle(
color:
Color(0xFF00897B),

fontWeight:
FontWeight.bold,
),
),


const Divider(
height: 25,
),


const Text(
'양안 홍채 X 좌표 차이',

style: TextStyle(
fontSize: 12,
color: Colors.black54,
),
),

Text(
irisXDifference
    .toStringAsFixed(4),

style: const TextStyle(
fontSize: 18,
fontWeight:
FontWeight.bold,
),
),
],
),
);
}


// ============================================================
// 기존 추천 카드
// ============================================================

Widget _buildRecommendationCard(
String status,
) {

String title = "";
String description = "";

if (status == "정상") {

title = "눈 건강 관리";

description =
"현재 눈 상태는 건강합니다. "
"지속적인 관리로 건강한 눈을 유지하세요.";

} else if (
status == "사시 위험") {

title = "주의 및 예방";

description =
"사시 위험 단계입니다. "
"눈의 피로를 풀어주고 "
"정기적인 관찰이 필요합니다.";

} else {

title = "리듬 맞추기";

description =
"“도약”을 개선하기 위한 콘텐츠로 "
"두 눈이 한 물체만 볼 수 있도록 훈련한다.";
}


return Container(
width: double.infinity,

padding:
const EdgeInsets.all(20),

decoration: BoxDecoration(
color:
const Color(0xFFF2F2F2),

borderRadius:
BorderRadius.circular(20),
),

child: Column(
crossAxisAlignment:
CrossAxisAlignment.start,

children: [

const Text(
"콘텐츠 추천",

style: TextStyle(
fontSize: 16,
color: Colors.black54,
),
),

const SizedBox(height: 15),

Text(
title,

style: const TextStyle(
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

style: const TextStyle(
fontSize: 14,
height: 1.5,
),
),
],
),
);
}


Future<ui.Image> _loadImage(
String path,
) async {

final data =
await File(path)
    .readAsBytes();

final codec =
await ui
    .instantiateImageCodec(
data,
);

final frame =
await codec
    .getNextFrame();

return frame.image;
}
}


// ============================================================
// 이하 기존 EyeCropperPainter 그대로
// ============================================================

class EyeCropperPainter
extends CustomPainter {

final ui.Image image;

final Map<String, dynamic>
cropRectData;

final List<dynamic>
pointsData;


EyeCropperPainter({
required this.image,
required this.cropRectData,
required this.pointsData,
});


@override
void paint(
Canvas canvas,
Size size,
) {

final Rect srcRect =
Rect.fromLTRB(

(cropRectData['left']
as num)
    .toDouble() *
image.width,

(cropRectData['top']
as num)
    .toDouble() *
image.height,

(cropRectData['right']
as num)
    .toDouble() *
image.width,

(cropRectData['bottom']
as num)
    .toDouble() *
image.height,
);


final Rect dstRect =
Rect.fromLTWH(
0,
0,
size.width,
size.height,
);


canvas.drawImageRect(
image,
srcRect,
dstRect,

Paint()
..filterQuality =
FilterQuality.high,
);


final double scaleX =
size.width /
srcRect.width;

final double scaleY =
size.height /
srcRect.height;


Map<String, Offset>
parsedPoints = {};


for (var point
in pointsData) {

final double originalX =
(point['x'] as num)
    .toDouble() *
image.width;

final double originalY =
(point['y'] as num)
    .toDouble() *
image.height;

final double drawX =
(originalX -
srcRect.left) *
scaleX;

final double drawY =
(originalY -
srcRect.top) *
scaleY;


parsedPoints[
point['type']] =
Offset(
drawX,
drawY,
);
}


Paint linePaint =
Paint()

..color =
const Color(
0xFF4DB6AC,
)

..strokeWidth = 1.5

..style =
PaintingStyle.stroke;


if (
parsedPoints
    .containsKey(
'R_OUTER') &&
parsedPoints
    .containsKey(
'R_IRIS')) {

canvas.drawLine(
parsedPoints[
'R_OUTER']!,

parsedPoints[
'R_IRIS']!,

linePaint,
);
}


if (
parsedPoints
    .containsKey(
'R_INNER') &&
parsedPoints
    .containsKey(
'R_IRIS')) {

canvas.drawLine(
parsedPoints[
'R_INNER']!,

parsedPoints[
'R_IRIS']!,

linePaint,
);
}


if (
parsedPoints
    .containsKey(
'L_INNER') &&
parsedPoints
    .containsKey(
'L_IRIS')) {

canvas.drawLine(
parsedPoints[
'L_INNER']!,

parsedPoints[
'L_IRIS']!,

linePaint,
);
}


if (
parsedPoints
    .containsKey(
'L_OUTER') &&
parsedPoints
    .containsKey(
'L_IRIS')) {

canvas.drawLine(
parsedPoints[
'L_OUTER']!,

parsedPoints[
'L_IRIS']!,

linePaint,
);
}


for (
var entry
in parsedPoints.entries
) {

Color pointColor =
entry.key
    .contains(
"IRIS",
)
? const Color(
0xFF4DB6AC,
)
    : const Color(
0xFFE57373,
);


canvas.drawCircle(
entry.value,
2.5,

Paint()
..color =
pointColor,
);


canvas.drawCircle(
entry.value,
1.0,

Paint()
..color =
Colors.white,
);
}


void drawText(
String text,
Offset p1,
Offset p2,
) {

Offset midPoint =
Offset(

(p1.dx + p2.dx) /
2,

(
(p1.dy + p2.dy) /
2
) -
10,
);


TextPainter textPainter =
TextPainter(

text: TextSpan(
text: text,

style:
const TextStyle(
color:
Colors.white,

fontSize: 10,

fontWeight:
FontWeight.bold,
),
),

textDirection:
TextDirection.ltr,
);


textPainter.layout();


textPainter.paint(
canvas,

Offset(
midPoint.dx -
(
textPainter.width /
2
),

midPoint.dy,
),
);
}


if (
parsedPoints
    .containsKey(
'R_OUTER') &&
parsedPoints
    .containsKey(
'R_IRIS')) {

drawText(
'L2',

parsedPoints[
'R_OUTER']!,

parsedPoints[
'R_IRIS']!,
);
}


if (
parsedPoints
    .containsKey(
'R_INNER') &&
parsedPoints
    .containsKey(
'R_IRIS')) {

drawText(
'L1',

parsedPoints[
'R_INNER']!,

parsedPoints[
'R_IRIS']!,
);
}


if (
parsedPoints
    .containsKey(
'L_INNER') &&
parsedPoints
    .containsKey(
'L_IRIS')) {

drawText(
'R1',

parsedPoints[
'L_INNER']!,

parsedPoints[
'L_IRIS']!,
);
}


if (
parsedPoints
    .containsKey(
'L_OUTER') &&
parsedPoints
    .containsKey(
'L_IRIS')) {

drawText(
'R2',

parsedPoints[
'L_OUTER']!,

parsedPoints[
'L_IRIS']!,
);
}
}


@override
bool shouldRepaint(
covariant CustomPainter
oldDelegate,
) =>
false;
}