package com.example.digiocular;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Matrix;
import android.media.ExifInterface;
import android.media.MediaMetadataRetriever;

import androidx.annotation.NonNull;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

import com.google.mediapipe.framework.image.BitmapImageBuilder;
import com.google.mediapipe.framework.image.MPImage;
import com.google.mediapipe.tasks.components.containers.NormalizedLandmark;
import com.google.mediapipe.tasks.core.BaseOptions;
import com.google.mediapipe.tasks.vision.core.RunningMode;
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarker;
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarkerResult;

import org.json.JSONArray;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.io.File;
import java.io.FileOutputStream;

public class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "com.example.digiocular/mediapipe";

    private static final int RIGHT_EYE_INNER = 133;
    private static final int RIGHT_EYE_OUTER = 33;
    private static final int RIGHT_IRIS_CENTER = 468;
    private static final int LEFT_EYE_INNER = 362;
    private static final int LEFT_EYE_OUTER = 263;
    private static final int LEFT_IRIS_CENTER = 473;

    private static final int RIGHT_IRIS_RIGHT = 469;
    private static final int RIGHT_IRIS_LEFT = 471;
    private static final int LEFT_IRIS_RIGHT = 476;
    private static final int LEFT_IRIS_LEFT = 474;

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler((call, result) -> {
                    if (call.method.equals("analyzeEyeDistances")) {
                        String imagePath = call.argument("imagePath");
                        if (imagePath != null) {
                            try {
                                result.success(processImageWithMediaPipe(imagePath));
                            } catch (Exception e) {
                                result.error("ANALYSIS_FAILED", e.getMessage(), null);
                            }
                        } else {
                            result.error("INVALID_ARGUMENT", "이미지 경로 없음", null);
                        }
                    } else if (call.method.equals("analyzePhoriaVideo")) {
                        String videoPath = call.argument("videoPath");
                        if (videoPath != null) {
                            new Thread(()->{
                                try {
                                    String resultJson = processVideoWithMediaPipe(videoPath);
                                    new android.os.Handler(android.os.Looper.getMainLooper()).post(() -> result.success(resultJson));
                                } catch (Exception e) {
                                    new android.os.Handler(android.os.Looper.getMainLooper()).post(() -> result.error("VIDEO_FAILED", e.getMessage(), null));
                                }
                            }).start();
                        } else {
                            result.error("INVALID_ARGUMENT", "영상 경로 없음", null);
                        }
                        } else {
                        result.notImplemented();
                        }
                    });
    }

    private String processImageWithMediaPipe(String imagePath) throws Exception {
        Bitmap bitmap = BitmapFactory.decodeFile(imagePath);
        if (bitmap == null) throw new Exception("이미지를 불러올 수 없습니다.");

        ExifInterface exif = new ExifInterface(imagePath);
        int orientation = exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL);
        int rotationDegrees = 0;
        if (orientation == ExifInterface.ORIENTATION_ROTATE_90) rotationDegrees = 90;
        else if (orientation == ExifInterface.ORIENTATION_ROTATE_180) rotationDegrees = 180;
        else if (orientation == ExifInterface.ORIENTATION_ROTATE_270) rotationDegrees = 270;

        if (rotationDegrees != 0) {
            Matrix matrix = new Matrix();
            matrix.postRotate(rotationDegrees);
            bitmap = Bitmap.createBitmap(bitmap, 0, 0, bitmap.getWidth(), bitmap.getHeight(), matrix, true);
        }

        MPImage mpImage = new BitmapImageBuilder(bitmap).build();
        BaseOptions baseOptions = BaseOptions.builder().setModelAssetPath("face_landmarker.task").build();
        FaceLandmarker.FaceLandmarkerOptions options = FaceLandmarker.FaceLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setRunningMode(RunningMode.IMAGE)
                .build();

        FaceLandmarker faceLandmarker = FaceLandmarker.createFromOptions(this, options);
        FaceLandmarkerResult detectionResult = faceLandmarker.detect(mpImage);

        if (detectionResult.faceLandmarks().isEmpty()) {
            faceLandmarker.close();
            throw new Exception("얼굴을 찾을 수 없습니다.");
        }

        List<NormalizedLandmark> landmarks = detectionResult.faceLandmarks().get(0);
        int imgWidth = bitmap.getWidth();
        int imgHeight = bitmap.getHeight();

        double rightEyeHeight = getDistance(landmarks, 159, 145, imgWidth, imgHeight);
        double rightEyeWidth = getDistance(landmarks, 33, 133, imgWidth, imgHeight);
        double leftEyeHeight = getDistance(landmarks, 386, 374, imgWidth, imgHeight);
        double leftEyeWidth = getDistance(landmarks, 362, 263, imgWidth, imgHeight);

        if ((rightEyeHeight / rightEyeWidth) < 0.15 || (leftEyeHeight / leftEyeWidth) < 0.15) {
            faceLandmarker.close();
            throw new Exception("눈을 감은 상태입니다.");
        }

        double r1 = getDistance(landmarks, RIGHT_EYE_INNER, RIGHT_IRIS_CENTER, imgWidth, imgHeight);
        double r2 = getDistance(landmarks, RIGHT_EYE_OUTER, RIGHT_IRIS_CENTER, imgWidth, imgHeight);
        double l1 = getDistance(landmarks, LEFT_EYE_INNER, LEFT_IRIS_CENTER, imgWidth, imgHeight);
        double l2 = getDistance(landmarks, LEFT_EYE_OUTER, LEFT_IRIS_CENTER, imgWidth, imgHeight);

        double sRight = r1 / r2;
        double sLeft = l1 / l2;
        double S = (sLeft > sRight) ? (sLeft / sRight) : (sRight / sLeft);

        String statusText = (S <= 1.139) ? "정상" : (S >= 1.333 ? "사시" : "사시 위험");

        float minX = Float.MAX_VALUE, minY = Float.MAX_VALUE, maxX = Float.MIN_VALUE, maxY = Float.MIN_VALUE;
        int[] cropIndices = {33, 133, 159, 145, 362, 263, 386, 374, 105, 334};
        for (int idx : cropIndices) {
            NormalizedLandmark p = landmarks.get(idx);
            if (p.x() < minX) minX = p.x();
            if (p.y() < minY) minY = p.y();
            if (p.x() > maxX) maxX = p.x();
            if (p.y() > maxY) maxY = p.y();
        }

        float paddingX = (maxX - minX) * 0.15f;
        float paddingY = (maxY - minY) * 0.4f;

        JSONObject cropRect = new JSONObject();
        cropRect.put("left", Math.max(0.0f, minX - paddingX));
        cropRect.put("top", Math.max(0.0f, minY - paddingY));
        cropRect.put("right", Math.min(1.0f, maxX + paddingX));
        cropRect.put("bottom", Math.min(1.0f, maxY + paddingY));

        JSONArray pointsArray = new JSONArray();
        int[] drawIndices = {RIGHT_EYE_OUTER, RIGHT_EYE_INNER, RIGHT_IRIS_CENTER, LEFT_EYE_INNER, LEFT_EYE_OUTER, LEFT_IRIS_CENTER};
        String[] drawTypes = {"R_OUTER", "R_INNER", "R_IRIS", "L_INNER", "L_OUTER", "L_IRIS"};
        for (int i = 0; i < drawIndices.length; i++) {
            NormalizedLandmark p = landmarks.get(drawIndices[i]);
            JSONObject point = new JSONObject();
            point.put("type", drawTypes[i]);
            point.put("x", p.x());
            point.put("y", p.y());
            pointsArray.put(point);
        }

        JSONObject resultJson = new JSONObject();
        resultJson.put("sRight", sRight);
        resultJson.put("sLeft", sLeft);
        resultJson.put("S", S);
        resultJson.put("statusText", statusText);
        resultJson.put("cropRect", cropRect);
        resultJson.put("points", pointsArray);

        faceLandmarker.close();
        return resultJson.toString();
    }

    private String processVideoWithMediaPipe(String videoPath) throws Exception {
        MediaMetadataRetriever retriever = new MediaMetadataRetriever();
        retriever.setDataSource(videoPath);

        long durationMs = Long.parseLong(retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION));
        String rotStr = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION);
        int rotationDegrees = rotStr != null ? Integer.parseInt(rotStr) : 0;

        BaseOptions baseOptions = BaseOptions.builder().setModelAssetPath("face_landmarker.task").build();
        FaceLandmarker.FaceLandmarkerOptions options = FaceLandmarker.FaceLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setRunningMode(RunningMode.IMAGE)
                .build();

        FaceLandmarker faceLandmarker = FaceLandmarker.createFromOptions(this, options);

        JSONArray timeSeriesData = new JSONArray();
        String capturedImagePath = "";
        boolean isCaptured = false;

        // 빨강(0~5s) S 후보
        List<Double> redSList = new ArrayList<>();

        // 초록(5~10s) "가림 제거 순간" 1프레임 S
        boolean greenSFound = false;
        double greenS = Double.NaN;
        double uncoverTimeSec = -1.0;
        double uncoverSRight = Double.NaN;
        double uncoverSLeft = Double.NaN;

        for (long timeMs = 0; timeMs < durationMs; timeMs += 100) {
            Bitmap frame = retriever.getFrameAtTime(timeMs * 1000, MediaMetadataRetriever.OPTION_CLOSEST);
            if (frame == null) continue;

            Bitmap processedFrame = frame;
            if (processedFrame.getConfig() != Bitmap.Config.ARGB_8888) {
                processedFrame = processedFrame.copy(Bitmap.Config.ARGB_8888, true);
                if (processedFrame != frame) frame.recycle();
            }

            if (rotationDegrees != 0) {
                boolean isPortraitVideo = (rotationDegrees == 90 || rotationDegrees == 270);
                boolean isAlreadyPortrait = processedFrame.getWidth() < processedFrame.getHeight();
                if (!(isPortraitVideo && isAlreadyPortrait)) {
                    Matrix matrix = new Matrix();
                    matrix.postRotate(rotationDegrees);
                    Bitmap rotatedFrame = Bitmap.createBitmap(
                            processedFrame, 0, 0,
                            processedFrame.getWidth(), processedFrame.getHeight(),
                            matrix, true
                    );
                    if (rotatedFrame != processedFrame) processedFrame.recycle();
                    processedFrame = rotatedFrame;
                }
            }

            double timeSec = timeMs / 1000.0;

            MPImage mpImage = new BitmapImageBuilder(processedFrame).build();
            FaceLandmarkerResult detectionResult = faceLandmarker.detect(mpImage);

            if (detectionResult.faceLandmarks().isEmpty()) {
                processedFrame.recycle();
                continue;
            }

            List<NormalizedLandmark> landmarks = detectionResult.faceLandmarks().get(0);
            int imgWidth = processedFrame.getWidth();
            int imgHeight = processedFrame.getHeight();

            // 눈 뜸(가짜 좌표/눈감음 방지)
            double rightEyeOpen = getDistance(landmarks, 159, 145, imgWidth, imgHeight)
                    / getDistance(landmarks, 33, 133, imgWidth, imgHeight);
            double leftEyeOpen = getDistance(landmarks, 386, 374, imgWidth, imgHeight)
                    / getDistance(landmarks, 362, 263, imgWidth, imgHeight);

            // 안각 픽셀 밝기(가림 여부)
            int rInnerX = clampInt((int) (landmarks.get(RIGHT_EYE_INNER).x() * imgWidth), 0, imgWidth - 1);
            int rInnerY = clampInt((int) (landmarks.get(RIGHT_EYE_INNER).y() * imgHeight), 0, imgHeight - 1);
            int rColor = processedFrame.getPixel(rInnerX, rInnerY);
            int rBright = (((rColor >> 16) & 0xff) + ((rColor >> 8) & 0xff) + (rColor & 0xff)) / 3;

            int lInnerX = clampInt((int) (landmarks.get(LEFT_EYE_INNER).x() * imgWidth), 0, imgWidth - 1);
            int lInnerY = clampInt((int) (landmarks.get(LEFT_EYE_INNER).y() * imgHeight), 0, imgHeight - 1);
            int lColor = processedFrame.getPixel(lInnerX, lInnerY);
            int lBright = (((lColor >> 16) & 0xff) + ((lColor >> 8) & 0xff) + (lColor & 0xff)) / 3;

            boolean isRightVisible = rightEyeOpen > 0.15 && rBright > 35;
            boolean isLeftVisible = leftEyeOpen > 0.15 && lBright > 35;
            boolean bothVisible = isRightVisible && isLeftVisible;

            // 그래프용 pos(기존 유지)
            double posRight = -1.0;
            double posLeft = -1.0;
            double rightIrisX = Double.NaN;
            double rightIrisY = Double.NaN;
            double leftIrisX = Double.NaN;
            double leftIrisY = Double.NaN;

            double irisWidthR = -1.0;
            double eyeWidthR = -1.0;
            double irisWidthL = -1.0;
            double eyeWidthL = -1.0;

            double sRight = -1.0;
            double sLeft = -1.0;
            double S = -1.0;

            if (isRightVisible) {
                double r1pos = getDistance(landmarks, RIGHT_EYE_INNER, RIGHT_IRIS_CENTER, imgWidth, imgHeight);
                eyeWidthR = getDistance(landmarks, RIGHT_EYE_INNER, RIGHT_EYE_OUTER, imgWidth, imgHeight);
                irisWidthR = getDistance(landmarks, RIGHT_IRIS_RIGHT, RIGHT_IRIS_LEFT, imgWidth, imgHeight);
                if (eyeWidthR > 0) {
                    posRight = r1pos / eyeWidthR;
                    double[] rightIris = normalizeIrisPosition(
                            landmarks,
                            RIGHT_EYE_INNER,
                            RIGHT_EYE_OUTER,
                            RIGHT_IRIS_CENTER,
                            imgWidth,
                            imgHeight
                    );
                    rightIrisX = rightIris[0];
                    rightIrisY = rightIris[1];
                }
            }

            if (isLeftVisible) {
                double l1pos = getDistance(landmarks, LEFT_EYE_INNER, LEFT_IRIS_CENTER, imgWidth, imgHeight);
                eyeWidthL = getDistance(landmarks, LEFT_EYE_INNER, LEFT_EYE_OUTER, imgWidth, imgHeight);
                irisWidthL = getDistance(landmarks, LEFT_IRIS_RIGHT, LEFT_IRIS_LEFT, imgWidth, imgHeight);
                if (eyeWidthL > 0) {
                    posLeft = l1pos / eyeWidthL;
                    double[] leftIris = normalizeIrisPosition(
                            landmarks,
                            LEFT_EYE_INNER,
                            LEFT_EYE_OUTER,
                            LEFT_IRIS_CENTER,
                            imgWidth,
                            imgHeight
                    );
                    leftIrisX = leftIris[0];
                    leftIrisY = leftIris[1];
                }
            }


            if (bothVisible) {
                double r1 = getDistance(landmarks, RIGHT_EYE_INNER, RIGHT_IRIS_CENTER, imgWidth, imgHeight);
                double r2 = getDistance(landmarks, RIGHT_EYE_OUTER, RIGHT_IRIS_CENTER, imgWidth, imgHeight);
                double l1 = getDistance(landmarks, LEFT_EYE_INNER, LEFT_IRIS_CENTER, imgWidth, imgHeight);
                double l2 = getDistance(landmarks, LEFT_EYE_OUTER, LEFT_IRIS_CENTER, imgWidth, imgHeight);

                if (r2 > 0 && l2 > 0) {
                    sRight = r1 / r2;
                    sLeft = l1 / l2;
                    S = (sLeft > sRight) ? (sLeft / sRight) : (sRight / sLeft);
                }
            }

            boolean isValidS = (S > 0 && bothVisible);

            // 10초 기준 구간
            boolean isRedPhase = (timeSec >= 0.0 && timeSec < 5.0);
            boolean isGreenPhase = (timeSec >= 10.0);

            // 빨강 구간: S 누적 (중앙값)
            if (isValidS && isRedPhase) {
                redSList.add(S);
            }



            if (isGreenPhase && !greenSFound) {
                if (isValidS) {
                    uncoverTimeSec = timeSec;
                    greenS = S;
                    uncoverSRight = sRight;
                    uncoverSLeft = sLeft;
                    greenSFound = true; // 첫 유효 S값을 찾았으므로 이후는 무시
                }
            }


            // 캡처(기존 유지)
            if (!isCaptured && bothVisible) {
                capturedImagePath = cropAndSaveEyes(processedFrame, landmarks);
                isCaptured = true;
            }

            // 프레임 데이터 저장(디버깅/그래프)
            if (posRight != -1.0 || posLeft != -1.0 || S > 0) {
                JSONObject frameData = new JSONObject();
                frameData.put("time", timeMs);
                frameData.put("posRight", posRight);
                frameData.put("posLeft", posLeft);
                if (!Double.isNaN(rightIrisX)) frameData.put("rightIrisX", rightIrisX);
                if (!Double.isNaN(rightIrisY)) frameData.put("rightIrisY", rightIrisY);
                if (!Double.isNaN(leftIrisX)) frameData.put("leftIrisX", leftIrisX);
                if (!Double.isNaN(leftIrisY)) frameData.put("leftIrisY", leftIrisY);

                frameData.put("sRight", sRight);
                frameData.put("sLeft", sLeft);
                frameData.put("rRight", sRight);
                frameData.put("rLeft", sLeft);
                frameData.put("S", S);

                frameData.put("isRightVisible", isRightVisible);
                frameData.put("isLeftVisible", isLeftVisible);
                frameData.put("rBright", rBright);
                frameData.put("lBright", lBright);

                frameData.put("eyeWidthR", eyeWidthR);
                frameData.put("irisWidthR", irisWidthR);
                frameData.put("eyeWidthL", eyeWidthL);
                frameData.put("irisWidthL", irisWidthL);

                timeSeriesData.put(frameData); // processedFrame.recycle();
            }

            processedFrame.recycle();
        }

        faceLandmarker.close();
        retriever.release();

        if (timeSeriesData.length() == 0) throw new Exception("영상에서 눈을 인식할 수 없었습니다.");

        double redS = median(redSList);

        double sDelta = Double.NaN;
        if (!Double.isNaN(redS) && !Double.isNaN(greenS) && redS > 0 && greenS > 0) {
            sDelta = (greenS > redS) ? (greenS / redS) : (redS / greenS);
        }

        String statusText;
        if (Double.isNaN(sDelta)) {
            statusText = "측정 실패";
        } else if (sDelta <= 1.139) {
            statusText = "정상";
        } else if (sDelta >= 1.333) {
            statusText = "사위 의심";
        } else {
            statusText = "사위 위험";
        }

        JSONObject resultJson = new JSONObject();
        resultJson.put("status", "success");
        resultJson.put("data", timeSeriesData);
        resultJson.put("capturedImagePath", capturedImagePath);

        resultJson.put("redS", redS);
        resultJson.put("greenS", greenS);
        resultJson.put("sDelta", sDelta);
        resultJson.put("uncoverTimeSec", uncoverTimeSec);
        resultJson.put("statusText", statusText);

        // (선택) 디버깅용
        resultJson.put("uncoverSRight", uncoverSRight);
        resultJson.put("uncoverSLeft", uncoverSLeft);

        return resultJson.toString();
    }

    private String cropAndSaveEyes(Bitmap bitmap, List<NormalizedLandmark> landmarks) {
        int imgWidth = bitmap.getWidth();
        int imgHeight = bitmap.getHeight();

        NormalizedLandmark leftIris = landmarks.get(LEFT_IRIS_CENTER);
        NormalizedLandmark rightIris = landmarks.get(RIGHT_IRIS_CENTER);

        float lx = leftIris.x() * imgWidth;
        float ly = leftIris.y() * imgHeight;
        float rx = rightIris.x() * imgWidth;
        float ry = rightIris.y() * imgHeight;

        double eyeDistance = Math.sqrt(Math.pow(lx - rx, 2) + Math.pow(ly - ry, 2));

        int cropW = (int) (eyeDistance * 1.5);
        int cropH = (int) (eyeDistance * 0.5);

        int centerX = (int) ((lx + rx) / 2);
        int centerY = (int) ((ly + ry) / 2);

        int cropX = centerX - (cropW / 2);
        int cropY = centerY - (cropH / 2);

        cropX = Math.max(0, cropX);
        cropY = Math.max(0, cropY);
        if (cropX + cropW > imgWidth) cropW = imgWidth - cropX;
        if (cropY + cropH > imgHeight) cropH = imgHeight - cropY;

        if (cropW <= 0 || cropH <= 0) return "";

        try {
            Bitmap croppedBitmap = Bitmap.createBitmap(bitmap, cropX, cropY, cropW, cropH);
            File file = new File(getCacheDir(), "phoria_capture_" + System.currentTimeMillis() + ".jpg");
            try (FileOutputStream out = new FileOutputStream(file)) {
                croppedBitmap.compress(Bitmap.CompressFormat.JPEG, 90, out);
                return file.getAbsolutePath();
            } finally {
                croppedBitmap.recycle();
            }
        } catch (Exception e) {
            e.printStackTrace();
            return "";
        }
    }

    private double getDistance(List<NormalizedLandmark> landmarks, int idx1, int idx2, int width, int height) {
        NormalizedLandmark p1 = landmarks.get(idx1);
        NormalizedLandmark p2 = landmarks.get(idx2);
        double x1 = p1.x() * width;
        double y1 = p1.y() * height;
        double x2 = p2.x() * width;
        double y2 = p2.y() * height;
        return Math.sqrt(Math.pow(x2 - x1, 2) + Math.pow(y2 - y1, 2));
    }

    private double[] normalizeIrisPosition(
            List<NormalizedLandmark> landmarks,
            int innerIdx,
            int outerIdx,
            int irisIdx,
            int width,
            int height
    ) {
        NormalizedLandmark inner = landmarks.get(innerIdx);
        NormalizedLandmark outer = landmarks.get(outerIdx);
        NormalizedLandmark iris = landmarks.get(irisIdx);

        double innerX = inner.x() * width;
        double innerY = inner.y() * height;
        double outerX = outer.x() * width;
        double outerY = outer.y() * height;
        double irisX = iris.x() * width;
        double irisY = iris.y() * height;

        double axisX = outerX - innerX;
        double axisY = outerY - innerY;
        double eyeWidth = Math.sqrt(axisX * axisX + axisY * axisY);

        if (eyeWidth <= 0) {
            return new double[]{Double.NaN, Double.NaN};
        }

        double unitX = axisX / eyeWidth;
        double unitY = axisY / eyeWidth;
        double irisDx = irisX - innerX;
        double irisDy = irisY - innerY;

        double normalizedX = (irisDx * unitX + irisDy * unitY) / eyeWidth;
        double normalizedY = (irisDx * -unitY + irisDy * unitX) / eyeWidth;

        return new double[]{normalizedX, normalizedY};
    }

    private int clampInt(int v, int min, int max) {
        return Math.max(min, Math.min(max, v));
    }

    private double median(List<Double> values) {
        if (values == null || values.isEmpty()) return Double.NaN;
        List<Double> copy = new ArrayList<>(values);
        Collections.sort(copy);
        int n = copy.size();
        if (n % 2 == 1) return copy.get(n / 2);
        return (copy.get(n / 2 - 1) + copy.get(n / 2)) / 2.0;
    }
}
