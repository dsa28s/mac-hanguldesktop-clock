# 한글시계 - 오늘도 수고한 당신에게

한글 글자로 현재 시각을 알려 주는 macOS 바탕화면 시계입니다. 메뉴 막대에 상주하며, 시계는 바탕화면 아이콘과 창 뒤에 깔립니다.

![한글시계](screenshot/Screen%20Shot%202017-09-29%20at%205.23.39%20PM.png)

이 저장소는 [dsa28s/mac-hanguldesktop-clock](https://github.com/dsa28s/mac-hanguldesktop-clock)(2017)을 최신 macOS에서 빌드하고 실행되도록 고친 버전입니다. 수정 내용은 `macos-modernization` 브랜치에 있습니다.

## 요구 사항

| 항목 | 내용 |
| --- | --- |
| 실행 | macOS 11 (Big Sur) 이상, **Intel(x86_64) Mac** |
| 확인한 환경 | Intel Mac, macOS 26 (Tahoe) |
| 빌드 | Xcode, CocoaPods, Node.js 22 (LTS) |

Apple Silicon은 지원하지 않습니다. 프로젝트가 `ARCHS = x86_64`로 고정되어 있고, 앱에 들어가는 Node 실행 파일도 Intel용입니다.

## 사용 방법

1. 앱을 실행하면 메뉴 막대에 아이콘이 생깁니다.
2. 메뉴의 **시계 테마**에서 블랙 또는 화이트를 고릅니다.
3. 시계가 바로 안 나오면 **시계 새로고침**을 누릅니다.
4. **환경설정**에서 Mac 부팅 시 자동 시작과 호환성 옵션(바탕화면 요소에 영향 주지 않기)을 정합니다.

### 권한

- **입력 모니터링**: 키보드 보조키(⌘ ⌃ ⌥ ⇧)로 시계를 조작하려면 시스템 설정 > 개인정보 보호 및 보안 > 입력 모니터링에서 앱을 허용해야 합니다.
- **위치**: 위치를 쓰는 위젯이 있을 때만 요청합니다.

### 시계 파일

시계 위젯은 `~/Library/Application Support/HangulClock/clocks` 폴더에서 읽습니다. 앱이 시작할 때 번들에 들어 있는 `블랙 한글시계.coffee`, `화이트 한글시계.coffee`를 이 폴더로 복사합니다.

### 문구

시계 위에 이름과 한 줄 문구가 표시됩니다. 원래 문구는 외부 문구 서버(`hangulclock.sangs.me`)에서 받아 왔지만 이 서버는 더 이상 응답하지 않습니다. 그래서 문구를 받지 못하면 기본 문구("오늘도 수고한 당신에게")를 표시하고, 시계는 항상 그려지도록 했습니다.

## 빌드

### 내 Mac에서 빌드

1. Xcode와 CocoaPods를 설치합니다.
2. Node.js 22를 [nodejs.org](https://nodejs.org)의 공식 설치 파일로 설치합니다. Homebrew 등 다른 방식의 Node는 앱에 넣을 수 없어서 빌드가 중단됩니다. Node 22가 아닌 버전도 빌드가 중단됩니다.
3. 의존성을 설치하고 빌드합니다.

```
git clone -b macos-modernization https://github.com/dayyhong-chekevara/mac-hanguldesktop-clock.git
cd mac-hanguldesktop-clock
pod install
xcodebuild -workspace "Hangul Clock for Mac.xcworkspace" -scheme "Hangul Clock" \
  -configuration Debug DEVELOPMENT_TEAM=<본인 Team ID> build
```

Xcode에서 빌드하려면 `Hangul Clock for Mac.xcworkspace`를 열고 Signing 설정에서 본인 Team을 고르세요. Team ID는 저장소에 넣지 않았습니다.

빌드할 때 `server/build.sh`가 위젯 서버를 빌드하고, 사용 중인 Node 22 실행 파일을 앱에 `localnode`로 넣습니다. 첫 빌드는 npm 패키지 설치 때문에 몇 분 걸립니다.

### GitHub Actions 빌드

`.github/workflows/build.yml`이 `master`와 `macos-modernization`에 푸시하거나 Pull Request를 만들 때, 그리고 Actions 탭에서 직접 실행할 때 앱을 빌드합니다. 결과물은 실행 기록의 Artifacts에서 `HangulClock-macos-intel`로 받습니다.

- 서명하지 않은 임시(ad-hoc) 서명 빌드입니다. 내려받은 앱이 막히면 `xattr -dr com.apple.quarantine <앱 경로>`를 실행하세요.
- `v1.0.0`처럼 `v`로 시작하는 태그를 푸시하면 같은 파일이 GitHub Releases에 올라갑니다.

## 수정한 내용 (원본 대비)

**앱 (Objective-C)**
- 최소 지원 macOS 10.10 → 11.0, 빌드 아키텍처 x86_64
- 비공개 WebKit 헤더를 없애고 공개 API(`WKWebView`)만 사용
- 폐기된 API 교체: 알림은 `UserNotifications`, 로그인 시 자동 시작은 `SMAppService`(macOS 13+), `NSTask` 실행 방식, 보안 아카이빙 등
- 위치 권한 요청과 입력 모니터링 권한 확인을 최신 방식으로 변경
- 데스크톱 창을 배경화면 창보다 위에 두도록 창 레벨 조정
- 환경설정 창의 겹치던 간격 수정, 환경설정에서 파일을 지울 때 앱이 죽던 문제 수정
- 앱에 서버 파일이 없거나 모니터 정보를 읽지 못해도 앱이 죽지 않도록 보호
- 업데이트 서버가 닫혀서 "업데이트 확인하기" 메뉴와 자동 업데이트(Sparkle)를 제거

**위젯 서버 (`server/`)**
- 번들 Node 5.1.1을 Node 22로 올리고, `fsevents` 2 API로 이식
- `server/build.sh`가 Node 버전과 번들 가능 여부를 검사하고, 빌드 결과가 비어 있으면 실패하도록 함
- 클라이언트 번들(`client.js`)이 비어 있어 시계가 안 그려지던 문제와 파일 이름 대소문자 오류 수정

**시계 위젯**
- 문구 서버가 없어도 시계가 그려지도록 명령을 수정하고 기본 문구 추가

## 알려진 제한

- Apple Silicon은 지원하지 않습니다.
- 최신 macOS에서는 배경화면 변경 감지가 동작하지 않을 수 있습니다(옛 파일 경로를 감시합니다).
- 앱을 시작할 때 `localnode` 프로세스를 모두 종료하므로, 같은 이름의 다른 앱(Übersicht 등)이 함께 종료될 수 있습니다.
- `Info.plist`의 `NSAllowsArbitraryLoads`가 켜져 있어 모든 주소로의 접속을 허용합니다.
- AppleScript 설정이 남아 있지만 정의 파일이 없어서 동작하지 않습니다.

## 폴더 구조

```
HangulClock/        앱 소스(Objective-C), 시계 위젯(.coffee), 화면 리소스
server/             위젯 서버(Übersicht 기반 Node 서버)
  build.sh          서버 빌드와 Node 번들 스크립트
  src/              서버·클라이언트 소스
  release/          빌드 결과(앱에 포함됨)
.github/workflows/  GitHub Actions 빌드
Podfile             CocoaPods 의존성(SocketRocket)
```

## 라이선스와 제작자

GPLv3 (GNU General Public License v3). [Übersicht](https://github.com/felixhageloh/uebersicht)를 바탕으로 만들어졌습니다.

- **MR.LEE / LEE SANG HUN** - 원 개발자 (https://github.com/dsa28s)
- **kattergil** - DMG 이미지 디자인, 일부 시계 디자인
