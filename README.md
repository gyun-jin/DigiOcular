# DigiOcular

## 📌 Project Overview

DigiOcular는 시기능 검사와 Vision Therapy 기능을 제공하는 Flutter 기반 애플리케이션입니다.  
사용자는 앱을 통해 사시·사위 관련 검사를 진행하고, 검사 결과와 훈련 기록을 확인할 수 있습니다.

## 🧐 Background

기존 시기능 검사와 훈련은 병원이나 전문 장비 중심으로 이루어지는 경우가 많아, 사용자가 일상에서 접근하기 어렵다는 한계가 있습니다.  
DigiOcular는 모바일·웹 환경에서 시기능 검사와 훈련 기록 관리를 제공하여 사용자의 접근성을 높이는 것을 목표로 합니다.

## ✨ Features

- Firebase Authentication 기반 로그인 / 회원가입
- 사시 검사 및 결과 확인
- 사위 검사 및 결과 확인
- Vision Therapy 게임 기능
- 날짜별 플레이 기록 조회
- 게임별 통계 확인
- 랭킹 조회
- 사용자 검사 결과 및 플레이 기록 저장

## 🛠 Tech Stack

### Frontend / App

- Flutter
- Dart

### Backend / Database

- Firebase Authentication
- Cloud Firestore
- Firebase Storage

### Libraries

- camera
- permission_handler
- syncfusion_flutter_charts

### Platform

- Android
- iOS
- Web

## 📱 Screenshots

| Home | Test | Stats |
|---|---|---|
| 이미지 | 이미지 | 이미지 |

## 📂 Project Structure

```text
lib
├── core
│   └── auth
├── features
│   ├── auth
│   ├── common
│   ├── home
│   ├── ranking
│   ├── stats
│   └── test
├── theme
├── firebase_options.dart
└── main.dart

## 🚀 Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Firebase project

### Installation

```bash
git clone https://github.com/gyun-jin/DigiOcular.git
cd DigiOcular
flutter pub get

## 📝 Convention

### Commit Message

```text
[브랜치 명] type : 내용
```

| Type | Description |
|---|---|
| feat | 새로운 기능 추가 |
| fix | 버그 수정 또는 typo |
| refactor | 리팩토링 |
| ui | UI 디자인 변경 |
| comment | 주석 추가 및 변경 |
| style | 코드 포맷팅 |
| test | 테스트 코드 |
| chore | 기타 변경사항 |
| init | 프로젝트 초기 생성 |
| rename | 파일 혹은 폴더명 수정 |
| remove | 파일 삭제 |

