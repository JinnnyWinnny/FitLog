# FitLog

몸무게, 식사, 운동을 기록하고 **오늘 증량/감량/유지** 상태를 알려주는 iOS 앱입니다.  
Apple ID 로그인, Apple Health 운동 연동, 친구와 iCloud 그룹 공유를 지원합니다.

## 주요 기능

| 기능 | 설명 |
|------|------|
| Apple ID 로그인 | Sign in with Apple |
| 프로필 설정 | 키, 몸무게, 성별, 목표 몸무게, 활동 수준 |
| 식사 기록 | 카탈로그·직접 입력, 날짜별 기록 |
| 운동 기록 | 카탈로그·직접 입력, **Apple Health**에서 가져오기 |
| 오늘의 밸런스 | 증량 / 감량 / 유지 자동 판단 |
| 몸무게 예측 | 패턴 기반 예상 몸무게 캘린더 |
| 그룹 공유 | 초대 코드 + iCloud(CloudKit)로 멤버 기록 공유 |

## 시작하기

1. [Xcode](https://apps.apple.com/app/xcode/id497799835) 설치
2. 프로젝트 열기:

```bash
open BodyBalance.xcodeproj
```

3. **Signing & Capabilities** → Team 선택
4. 시뮬레이터 또는 본인 iPhone에서 실행

## TestFlight / App Store

Apple Developer Program ($99/년) 가입 후 TestFlight로 친구 초대, App Store 출시가 가능합니다.

## 요구 사항

- iOS 17.0+
- Xcode 15.0+
