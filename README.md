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
페이지의 macOS 설정 → '옮기는 방법 · 직접 할 것 →'을 누르면 같은 내용이 단계별 안내로 열립니다.
아래 명령의 `…/macos.sh)" --` 부분은 모두 같습니다.

```
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/leekunwu/mac-kit/main/macos.sh)" -- <명령>
```

| 명령 | 하는 일 |
|---|---|
| `export` | 이전 Mac 설정을 `~/Downloads/Mac Kit 설정.zip`으로 내보내기 (읽기만 함) |
| `apply` | 새 Mac에 적용. 적용 직전 자동 백업 |
| `apply --dry-run` | 바뀔 내용만 보여 주기 (아무것도 바꾸지 않음) |
| `apply --github` | 다운로드 폴더의 zip 대신 GitHub `presets/macos/`의 설정 사용 |
| `apply --from <zip 또는 폴더>` | 지정한 파일로 적용 |
| `backup` | 현재 설정만 백업 |
| `restore` | 가장 최근 백업으로 되돌리기 (`restore "<백업 폴더>"`로 지정 가능) |

### 옮겨지는 범위 (맥북 macOS 26.5 → 맥미니 macOS 27에서 확인)
- ✅ Dock(크기·확대·위치·효과·고정 앱·폴더), 핫코너, 트랙패드·마우스·키보드 값
- ⚠️ 화면 모양 값(아이콘 스타일·강조 색상 등)은 저장되지만 즉시 반영은 Dock뿐
- ❌ 손쉬운 사용(스크롤 확대·포인터 크기): macOS가 쓰기를 막음. 적용 결과에 이전 Mac 값만 표시
- ❓ 직접 고른 배경화면 적용은 시험하지 않음
- 대상 아님: 화면 배율, 스크린샷 저장 위치, 앱 권한, Wi-Fi·키체인·iCloud·알림

### 1. 이전 Mac에서 내보내기
`export` 실행 → 1/3 설정값, 2/3 Dock, 3/3 배경화면 순서로 진행 → `==> 완료`가 나온 뒤
`~/Downloads/Mac Kit 설정.zip`이 생깁니다. 완료 전에 손으로 압축하면 Dock 파일이 비어 있습니다.

### 2. 새 Mac으로 보내기 (AirDrop)
zip 우클릭 → 공유 → AirDrop → 새 Mac. 새 Mac 다운로드 폴더에 그대로 둡니다.
이름에 숫자가 붙거나 한글이 자모 분리형으로 저장돼도 `Mac Kit*.zip` 중 가장 최근 파일을 찾습니다.

### 3. 새 Mac에 적용
- 앱과 함께: 페이지에서 앱과 '이전 Mac 설정 적용'을 체크 → 하단 '명령 복사'. 앱 설치 뒤에 적용됩니다.
- 설정만: `apply`. 설치 안 된 앱은 Dock에서 빠지니, 앱 설치 뒤 `apply`를 다시 실행하면 채워집니다.

### 4. 직접 할 것 (새 Mac 시스템 설정)
- [ ] 손쉬운 사용 › 확대/축소 › '보조 키와 함께 스크롤 동작을 사용하여 확대/축소' 켜고 보조 키 고르기
- [ ] 손쉬운 사용 › 디스플레이 › 포인터 › 포인터 크기 (이전 Mac 값은 `apply` 결과에 표시)
- [ ] 외관 › 아이콘 및 위젯 스타일 다시 고르기 (앱·런치패드에도 반영)
- [ ] 스크린샷 저장 위치: ⌘⇧5 → 옵션 → 저장 위치
- [ ] Dock에서 빠진 앱 설치 후 `apply` 다시 실행
- [ ] 재시동 후 화면 모양·트랙패드 확인

### 5. 내 GitHub에 백업 (선택)
- 경로: `leekunwu/mac-kit` 저장소의 `presets/macos/`
- 올릴 파일: zip 안의 `settings.tsv`, `dock-apps.txt`, `dock-folders.txt` (+ 있으면 `wallpaper.*`)
- 방법: https://github.com/leekunwu/mac-kit/upload/main/presets/macos 에서 파일을 끌어다 놓고 Commit changes
- 확인: https://github.com/leekunwu/mac-kit/tree/main/presets/macos
- 이후 어느 Mac에서든 `apply --github`로 적용합니다. 다시 올리면 같은 이름 파일을 덮어씁니다.
- 공개 저장소라 누구나 볼 수 있습니다. Dock 경로에 앱·폴더 이름이 들어가니 확인 후 올리세요.

### 백업과 되돌리기
- `apply` 직전 자동 백업, 위치: `~/Library/Application Support/Mac Kit/backups/날짜-시간/`
- 내용: Dock, 전역 설정, 손쉬운 사용, 트랙패드·마우스 설정 묶음 8개(.plist)와 당시 배경화면 경로(`wallpaper.txt`)
- 적용할 때마다 새 폴더가 생겨 덮어쓰지 않습니다. `apply --no-backup`은 백업을 건너뜁니다.
- `restore`는 묶음을 통째로 되돌리므로, 적용 뒤 직접 바꾼 같은 묶음 설정도 백업 시점으로 돌아갑니다.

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
