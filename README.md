# 한글시계 - 오늘도 수고한 당신에게
### Hangul Clock for Mac (Desktop Widget)
![Screenshot!](https://github.com/dsa28s/mac-hanguldesktop-clock/blob/master/screenshot/Screen%20Shot%202017-09-29%20at%205.23.39%20PM.png?raw=true)
"누군가에게 위로받고싶어" 라고 생각이 들어 감성적으로 만들었어요.
한글로 이루어진 시계와 위로의 말이 출력됩니다.
바탕화면 위젯으로 사용할 수 있으며 마치 바탕화면처럼(?) 사용하면 됩니다. 
즉, 바탕화면에 있는 아이콘과 배경화면에는 아무런 주지 않는다는거죠.

## 한글시계 사용하기
다운로드 : https://hangulclock.today

1. 다운로드 완료 후 dmg 파일을 마운트해주세요!
2. 응용프로그램 폴더로 드래그!
![2. 응용프로그램 폴더로 드래그!](https://raw.githubusercontent.com/dsa28s/mac-hanguldesktop-clock/master/screenshot/%E1%84%89%E1%85%B3%E1%84%8F%E1%85%B3%E1%84%85%E1%85%B5%E1%86%AB%E1%84%89%E1%85%A3%E1%86%BA%202017-02-08%20%E1%84%8B%E1%85%A9%E1%84%92%E1%85%AE%203.30.25.png)
3. 앱 실행 > 상단바에서 원하는 테마 선택
![2. 응용프로그램 폴더로 드래그!](https://raw.githubusercontent.com/dsa28s/mac-hanguldesktop-clock/master/screenshot/%E1%84%89%E1%85%B3%E1%84%8F%E1%85%B3%E1%84%85%E1%85%B5%E1%86%AB%E1%84%89%E1%85%A3%E1%86%BA%202017-02-08%20%E1%84%8B%E1%85%A9%E1%84%92%E1%85%AE%203.33.34.png)
4. 끝!

### 실행조건
macOS 11 (Big Sur) 이상

* Intel(x86_64) Mac용 빌드입니다(`ARCHS = x86_64`).
* 키보드 보조키(⌘/⌃/⌥/⇧) 상호작용을 쓰려면 시스템 설정 > 개인정보 보호 및 보안 > 입력 모니터링에서 앱을 허용해야 합니다.

### 빌드
1. Xcode, CocoaPods, 그리고 **Node.js 22 (LTS)** 가 필요합니다. Node.js는 https://nodejs.org 의 공식 설치 파일로 설치하세요 (Homebrew 등 다른 방식의 Node는 앱에 포함할 수 없어 빌드가 중단됩니다).
2. ```
pod install
open "Hangul Clock for Mac.xcworkspace"
```
빌드 시 `server/build.sh`가 위젯 서버를 빌드하고, 사용 중인 Node 22 실행 파일을 앱에 `localnode`로 포함합니다 (첫 빌드는 npm 패키지 설치 때문에 몇 분 걸립니다).
CocoaPods로 SocketRocket 0.7.x, Sparkle 1.27.x를 설치합니다 (Podfile.lock은 `pod install` 시 새로 생성됩니다).

### 문구
문구는 '문구서버' 로부터 받아오며, 곧 사용자가 변경할 수 있도록 업데이트 될 예정입니다.

## 라이센스
GPLv3(GNU General Public License v3)
Based on Uberchlet

## Authors
* **MR.LEE(leeshoon1344@gmail.com) / LEE SANG HUN** - *Main developer* (https://github.com/dsa28s)
* **kattergil(kattergil331@gmail.com)** - *DMG-Image Design / Partialy clock design*
