# Mac Kit

단일 HTML 앱 설치 페이지. 프리셋은 공개 GitHub 저장소의 폴더에서 자동 조회합니다.

## 배포
1. ZIP 내용물을 저장소 루트에 올립니다. index.html과 presets 폴더가 같은 위치여야 합니다.
2. Settings → Pages → Deploy from a branch → main → /(root).
3. 배포된 페이지에서 확인합니다.

표준 `https://사용자명.github.io/mac-kit/` 주소에서는 저장소를 자동 인식합니다.
커스텀 도메인·로컬 실행·다른 브랜치라면 `app.js`의 `github` 설정을 수정하세요. (현재 `leekunwu/mac-kit`, `main`으로 지정되어 있습니다.)

```js
github: { owner: "leekunwu", repo: "mac-kit", branch: "main" }
```

## 원라인 설치
페이지 하단에서 '원라인 · 프리셋 포함'을 고르고 명령을 복사해 터미널에 붙여넣습니다.

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/leekunwu/mac-kit/main/setup.sh)" -- --presets steermouse,vorssaint steermouse vorssaint
```

`setup.sh`는 Homebrew가 없으면 공식 스크립트로 설치하고, 선택한 앱을 설치한 뒤(이미 설치된 앱은 건너뜀)
프리셋 파일을 `~/Downloads/Mac Kit 프리셋/`에 내려받습니다. 설정 가져오기는 각 앱에서 직접 진행합니다.
'brew만'을 고르면 기존처럼 `brew install --cask` 명령만 복사합니다.

## macOS 설정 옮기기 (매뉴얼)
`macos.sh`로 이전 Mac의 설정을 새 Mac에 옮깁니다. GitHub에 올리지 않고 AirDrop만으로 됩니다.

- 확인된 것 (맥북 macOS 26.5 → 맥미니 macOS 27): Dock(크기·확대·위치·효과·고정 앱·폴더)·핫코너, 트랙패드·마우스·키보드 값
- 일부만: 아이콘 스타일·강조 색상 등 화면 모양 값은 저장되지만 즉시 반영은 Dock뿐입니다. 나머지는 시스템 설정 → 외관에서 다시 골라 주세요.
- 안 되는 것: 손쉬운 사용(스크롤 확대·포인터 크기 등)은 macOS가 쓰기를 막아 적용 결과에 이전 Mac 값만 보여 줍니다. 직접 설정하세요.
- 확인 안 된 것: 배경화면(직접 고른 사진) 적용은 실제로 시험하지 않았습니다.
- 옮기지 않는 것: 화면 배율, 스크린샷 저장 위치, 앱 권한, Wi-Fi·키체인·iCloud·알림

### 1. 이전 Mac에서 내보내기
페이지의 macOS 설정 → '① 이전 Mac: 내보내기'를 눌러 복사하고 터미널에 붙여넣습니다.

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/leekunwu/mac-kit/main/macos.sh)" -- export
```

설정을 읽기만 하며, 이전 Mac은 바뀌지 않습니다. 끝나면 `~/Downloads/Mac Kit 설정.zip`이 생기고 Finder가 열립니다.

### 2. AirDrop으로 보내기
`Mac Kit 설정.zip` 우클릭 → 공유 → AirDrop → 새 Mac.
새 Mac에서는 다운로드 폴더에 저장된 그대로 둡니다. 같은 이름이 있어 `Mac Kit 설정 2.zip`처럼 저장돼도
가장 최근 파일을 자동으로 찾습니다.

### 3. 새 Mac에 적용
- 앱 설치와 함께: 페이지에서 앱과 '이전 Mac 설정 적용'을 체크 → 하단 '명령 복사' → 터미널.
  앱을 먼저 설치한 뒤 설정을 적용하므로 Dock 고정 앱이 빠지지 않습니다.
- 설정만: '② 새 Mac: 설정만 적용' 또는

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/leekunwu/mac-kit/main/macos.sh)" -- apply
```

설정 출처는 ①`--from 파일` → ②다운로드 폴더의 `Mac Kit 설정*.zip` → ③GitHub `presets/macos/` 순서로 찾습니다.
`--dry-run`을 붙이면 바꾸지 않고 무엇을 바꿀지만 보여 줍니다.
설치되지 않은 앱은 Dock에서 빼고(물음표 아이콘 방지), Launchpad는 새 macOS의 '앱'으로 바꿉니다.

### 백업과 되돌리기
적용 직전에 현재 설정을 자동으로 백업합니다. 직접 백업하려면 `-- backup`.

- 위치: `~/Library/Application Support/Mac Kit/backups/날짜-시간/`
- 내용: 바뀌는 설정 묶음 8개를 통째로 저장한 `.plist` 파일(Dock, 전역 설정, 손쉬운 사용, 트랙패드·마우스)과
  당시 배경화면 경로(`wallpaper.txt`)
- 적용할 때마다 새 폴더가 생기므로 이전 백업을 덮어쓰지 않습니다.
- 되돌리기: `-- restore`는 가장 최근 백업을, `-- restore "폴더 경로"`는 지정한 백업을 복원하고 Dock을 다시 시작합니다.
- 묶음을 통째로 되돌리므로, 적용 뒤에 직접 바꾼 같은 묶음의 설정도 함께 백업 시점으로 돌아갑니다.

### 문제가 생기면
- 손쉬운 사용은 전체 디스크 접근 권한을 준 터미널에서도 적용되지 않았습니다(macOS 27). 시스템 설정에서 직접 바꾸세요.
- 여러 Mac에서 계속 쓰려면 zip 안의 `settings.tsv`, `dock-apps.txt`, `dock-folders.txt`(와 배경화면)를
  `presets/macos/`에 올리세요. 공개 저장소이므로 내용을 확인한 뒤 올립니다.

## 화면 테마
오른쪽 위 버튼으로 자동(시스템 설정)·라이트·다크를 바꿉니다. 선택은 브라우저에 저장됩니다.

## 앱 추가
`app.js`의 `groups`에 항목을 추가합니다. brew 앱은 `cask`, 링크는 `url`을 넣습니다.

API 키나 토큰은 넣지 않습니다. 공개 저장소만 지원합니다.

## 프리셋 추가 — HTML 수정 불필요
`presets/앱-id/` 폴더에 실제 파일을 업로드하고 커밋하세요.
페이지에서 '새로고침'을 누르거나 페이지를 다시 열면 표시됩니다.
파일이 없는 앱에는 프리셋 영역이 나타나지 않습니다.

앱이 설정 가져오기를 지원하지 않아 직접 설정해야 하면 `.txt` 파일로 올리세요.
'수동 설정 안내'로 표시되고, 누르면 내용이 페이지에 바로 펼쳐집니다. (예: `presets/itsycal/Itsycal 설정.txt`)
하위 폴더도 포함하며 파일명이 그대로 표시 이름이 됩니다.

예:
```
presets/steermouse/Expert-기본.settings
presets/steermouse/Expert-음악.settings
presets/aldente/기본설정.실제확장자
```

위 확장자는 예시입니다. 앱이 내보낸 실제 파일을 그대로 사용하세요.
빈 폴더에 넣어둔 `.gitkeep`은 GitHub에서 폴더를 유지하는 용도이며 화면에는 나타나지 않습니다.
폴더별 파일 개수 제한은 앱에서 두지 않습니다. 숨김 파일·숨김 폴더는 표시하지 않습니다.
GitHub API가 전체 목록을 잘라 반환하면 오류를 표시합니다.

프리셋 파일을 누르면 GitHub Raw에서 받아 바로 다운로드합니다. 실패하면 새 탭에서 파일을 엽니다.
실제 앱 설정 가져오기는 앱에서 직접 진행합니다.

## 폴더 목록
- `presets/google-chrome/`
- `presets/notion/`
- `presets/google-drive/`
- `presets/libreoffice/`
- `presets/obsidian/`
- `presets/parsec/`
- `presets/claude/`
- `presets/claude-code/`
- `presets/paseo/`
- `presets/aside/`
- `presets/iina/`
- `presets/splice/`
- `presets/mediainfo/`
- `presets/ocenaudio/`
- `presets/localsend/`
- `presets/keka/`
- `presets/qlmarkdown/`
- `presets/figma/`
- `presets/steermouse/`
- `presets/vorssaint/`
- `presets/aldente/`
- `presets/itsycal/`
- `presets/catchtype/`
- `presets/filee/`
- `presets/claude-in-chrome/`
- `presets/allow-copy-plus/`
- `presets/rhwp/`
- `presets/chrome-remote-desktop/`
- `presets/google-sheets-crosshair/`

## 주의
- 공개 저장소의 파일은 공개됩니다. API 키·토큰·라이선스·비밀번호·계정 정보는 절대 업로드하지 마세요.
- 설정 파일 내용을 확인한 뒤 업로드하세요. 자동 비밀정보 검사는 제공하지 않습니다.
- GitHub의 비인증 API는 일반적으로 IP별 조회 제한이 있습니다. 이 페이지는 전체 폴더를 한 번의 tree API 요청으로 조회합니다. API 제한·장애 시 목록은 표시되지 않을 수 있습니다.
- 로컬 폴더를 직접 자동 스캔하는 기능은 아닙니다. GitHub에 커밋된 파일을 조회합니다.
- 프로그램 설치 명령은 Homebrew가 설치된 맥에서 실행합니다. 터미널은 자동으로 열리지 않습니다.
- 프리셋 조회 변경 외 기존 v4 기반 레이아웃과 사용자 제공 로고 경로를 사용합니다. 로고 실패 시 기본 문서 SVG를 표시합니다.
- 이미지 표시·실제 앱 설치·실제 저장소 연결은 실행 검증하지 않았습니다. JS 구문, 폴더 매핑, ZIP 구성을 점검했습니다.
