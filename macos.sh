#!/bin/bash
# Mac Kit · macOS 설정 옮기기
#
# 이전 Mac에서 내보내기:
#   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/leekunwu/mac-kit/main/macos.sh)" -- export
# 새 Mac에 적용 (적용 전 현재 설정을 자동 백업). 다운로드 폴더에 AirDrop으로 받은
# 'Mac Kit 설정.zip'이 있으면 그것을, 없으면 GitHub presets/macos/ 를 씁니다:
#   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/leekunwu/mac-kit/main/macos.sh)" -- apply
# 미리보기만:  ... -- apply --dry-run
# 백업만:      ... -- backup
# 되돌리기:    ... -- restore
#
# 대상: Dock(크기·확대·위치·자동 숨김·고정 앱·폴더)·핫코너, 화면 모양 값, 배경화면, 입력(트랙패드·마우스·키보드).
# 손쉬운 사용은 내보내기만 하고, 적용 때는 값만 보여 줍니다(macOS가 쓰기를 막음).
# 제외: 화면 배율, 앱 권한, Wi-Fi·키체인·iCloud·알림 등.

set -u

OWNER="leekunwu"
REPO="mac-kit"
BRANCH="main"
RAW="https://raw.githubusercontent.com/$OWNER/$REPO/$BRANCH/presets/macos"

EXPORT_DIR="${MAC_KIT_EXPORT_DIR:-$HOME/Downloads/Mac Kit 설정}"
BACKUP_ROOT="$HOME/Library/Application Support/Mac Kit/backups"
WALLPAPER_DIR="$HOME/Pictures/Mac Kit"

TAB="$(printf '\t')"

say() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
note() { printf '  %s\n' "$*"; }

# ---------------------------------------------------------------------------
# 설정 범위: rule 구역 도메인 '키 패턴(정규식)' '제외 패턴'
#   도메인 앞의 currentHost: 는 defaults -currentHost 를 뜻합니다.
# ---------------------------------------------------------------------------
RULES=""
rule() { RULES+="$1$TAB$2$TAB$3$TAB${4:-}"$'\n'; }

rule dock com.apple.dock \
  '^(tilesize|largesize|magnification|autohide|autohide-delay|autohide-time-modifier|orientation|mineffect|minimize-to-application|show-recents|show-process-indicators|launchanim|static-only|mru-spaces|expose-group-apps|showhidden|scroll-to-open|wvous-(tl|tr|bl|br)-(corner|modifier))$'

rule appearance NSGlobalDomain \
  '^(AppleInterfaceStyle|AppleInterfaceStyleSwitchesAutomatically|AppleAccentColor|AppleHighlightColor|AppleAquaColorVariant|AppleIcon.*|AppleReduceDesktopTinting|AppleShowScrollBars|AppleMenuBarVisibleInFullscreen|_HIHideMenuBar|NSGlass.*|NSTableViewDefaultSizeMode|AppleActionOnDoubleClick|AppleMiniaturizeOnDoubleClick)$'

rule accessibility com.apple.universalaccess \
  '^(closeView.*|mouseDriverCursorSize|reduceTransparency|reduceMotion|increaseContrast|differentiateWithoutColor)$' \
  '^(closeViewZoomDisplayID|closeViewZoomFactor|closeViewZoomedIn)$'

rule input NSGlobalDomain \
  '^(com\.apple\.swipescrolldirection|com\.apple\.mouse\..*|com\.apple\.trackpad\..*|com\.apple\.scrollwheel\.scaling|com\.apple\.keyboard\.fnState|KeyRepeat|InitialKeyRepeat|ApplePressAndHoldEnabled|AppleKeyboardUIMode|AppleEnableSwipeNavigateWithScrolls|AppleEnableMouseSwipeNavigateWithScrolls|NSAutomatic.*Enabled|WebAutomatic.*Enabled)$'
rule input currentHost:NSGlobalDomain '^com\.apple\.mouse\.tapBehavior$'

for domain in com.apple.AppleMultitouchTrackpad com.apple.driver.AppleBluetoothMultitouch.trackpad \
  com.apple.AppleMultitouchMouse com.apple.driver.AppleBluetoothMultitouch.mouse; do
  rule input "$domain" '.*' '^(version|UserPreferences)$'
done

# defaults 호출: 도메인 앞에 currentHost: 가 있으면 -currentHost 를 붙입니다.
prefs() {
  local action="$1" domain="$2"
  shift 2

  case "$domain" in
    currentHost:*) defaults -currentHost "$action" "${domain#currentHost:}" "$@" ;;
    *) defaults "$action" "$domain" "$@" ;;
  esac
}

# 도메인의 최상위 키 이름을 한 줄씩 출력합니다.
list_keys() {
  prefs read "$1" 2>/dev/null \
    | sed -nE 's/^    ("([^"]+)"|([^ "=]+)) = .*/\2\3/p'
}

# ---------------------------------------------------------------------------
# 내보내기
# ---------------------------------------------------------------------------
export_values() {
  local out="$1" section domain pattern exclude key type value count=0

  while IFS="$TAB" read -r section domain pattern exclude; do
    [ -z "$section" ] && continue

    while IFS= read -r key; do
      [ -z "$key" ] && continue
      [[ "$key" =~ $pattern ]] || continue
      [ -n "$exclude" ] && [[ "$key" =~ $exclude ]] && continue

      type="$(prefs read-type "$domain" "$key" 2>/dev/null | sed 's/^Type is //')"

      case "$type" in
        boolean | integer | float | string) ;;
        *) continue ;;
      esac

      value="$(prefs read "$domain" "$key" 2>/dev/null)" || continue

      case "$value" in
        *"$TAB"* | *$'\n'*) continue ;;
      esac

      printf '%s\t%s\t%s\t%s\t%s\n' "$section" "$domain" "$key" "$type" "$value" >> "$out"
      count=$((count + 1))
    done <<< "$(list_keys "$domain")"
  done <<< "$RULES"

  note "설정값 ${count}개"
}

url_to_path() {
  local url="$1"
  url="${url#file://}"
  url="${url%/}"
  printf '%b' "${url//%/\\x}"
}

home_to_tilde() {
  case "$1" in
    "$HOME"/*) printf '~/%s' "${1#"$HOME"/}" ;;
    *) printf '%s' "$1" ;;
  esac
}

extract() {
  plutil -extract "$1" raw -o - "$2" 2>/dev/null
}

export_dock_items() {
  local plist apps others i type url path apps_count=0 others_count=0
  plist="$(mktemp)"
  apps="$1"
  others="$2"

  defaults export com.apple.dock "$plist" 2>/dev/null || { rm -f "$plist"; return; }

  i=0
  while [ "$i" -lt 200 ] && plutil -extract "persistent-apps.$i" xml1 -o /dev/null "$plist" 2>/dev/null; do
    type="$(extract "persistent-apps.$i.tile-type" "$plist")"
    [ -z "$type" ] && break

    case "$type" in
      spacer-tile) echo "spacer" >> "$apps" ;;
      small-spacer-tile) echo "small-spacer" >> "$apps" ;;
      flex-spacer-tile) echo "flex-spacer" >> "$apps" ;;
      *)
        url="$(extract "persistent-apps.$i.tile-data.file-data._CFURLString" "$plist")"
        if [ -n "$url" ]; then
          path="$(url_to_path "$url")"
          printf 'app\t%s\n' "$(home_to_tilde "$path")" >> "$apps"
          apps_count=$((apps_count + 1))
        fi
        ;;
    esac

    i=$((i + 1))
  done

  i=0
  while [ "$i" -lt 200 ] && plutil -extract "persistent-others.$i" xml1 -o /dev/null "$plist" 2>/dev/null; do
    [ -z "$(extract "persistent-others.$i.tile-type" "$plist")" ] && break
    url="$(extract "persistent-others.$i.tile-data.file-data._CFURLString" "$plist")"

    if [ -n "$url" ]; then
      path="$(url_to_path "$url")"
      printf 'folder\t%s\t%s\t%s\t%s\n' \
        "$(home_to_tilde "$path")" \
        "$(extract "persistent-others.$i.tile-data.arrangement" "$plist")" \
        "$(extract "persistent-others.$i.tile-data.displayas" "$plist")" \
        "$(extract "persistent-others.$i.tile-data.showas" "$plist")" >> "$others"
      others_count=$((others_count + 1))
    fi

    i=$((i + 1))
  done

  rm -f "$plist"
  note "Dock 고정 앱 ${apps_count}개 · 폴더 ${others_count}개"
}

current_wallpaper() {
  local path url store="$HOME/Library/Application Support/com.apple.wallpaper/Store/Index.plist"

  # macOS 14 이상: 배경화면 저장소에서 사용자가 고른 이미지 경로를 찾습니다.
  if [ -f "$store" ]; then
    url="$(plutil -p "$store" 2>/dev/null | grep -oE '"file://[^"]+"' | head -1 | tr -d '"')"
    if [ -n "$url" ]; then
      path="$(url_to_path "$url")"
      [ -f "$path" ] && { printf '%s\n' "$path"; return; }
    fi
  fi

  osascript -e 'tell application "System Events" to get POSIX path of (picture of desktop 1 as alias)' 2>/dev/null \
    || osascript -e 'tell application "System Events" to get picture of desktop 1' 2>/dev/null
}

export_wallpaper() {
  local dir="$1" path ext

  path="$(current_wallpaper)"

  if [ -z "$path" ] || [ ! -f "$path" ]; then
    note "배경화면: macOS 기본·동적 배경화면이거나 확인 못 함 → 건너뜀"
    return
  fi

  case "$path" in
    /System/* | /Library/*)
      printf 'wallpaper\tsystem\t%s\n' "$path" >> "$dir/settings.tsv"
      note "배경화면: macOS 기본 ($(basename "$path"))"
      ;;
    *)
      ext="${path##*.}"
      cp "$path" "$dir/wallpaper.$ext"
      printf 'wallpaper\tfile\twallpaper.%s\n' "$ext" >> "$dir/settings.tsv"
      note "배경화면: $(basename "$path") 복사"
      ;;
  esac
}

do_export() {
  local dir="$EXPORT_DIR"

  say "macOS 설정 내보내기 → $dir"
  rm -rf "$dir"
  mkdir -p "$dir"

  {
    echo "# Mac Kit macOS 설정"
    echo "# macOS $(sw_vers -productVersion) · $(date '+%Y-%m-%d %H:%M')"
  } > "$dir/settings.tsv"

  touch "$dir/dock-apps.txt" "$dir/dock-folders.txt"
  note "1/3 설정값 읽는 중"
  export_values "$dir/settings.tsv"
  note "2/3 Dock 고정 앱 읽는 중"
  export_dock_items "$dir/dock-apps.txt" "$dir/dock-folders.txt"
  note "3/3 배경화면 확인 중 (권한 창이 뜨면 허용 또는 거부를 눌러 주세요)"
  export_wallpaper "$dir"

  rm -f "$dir.zip"
  ditto -c -k --keepParent "$dir" "$dir.zip"

  say "완료 · 이 메시지가 나온 뒤에 압축 파일을 보내 주세요"
  echo "폴더: $dir"
  echo "압축: $dir.zip  ← 이 파일을 새 Mac으로 보내 주세요 (AirDrop 등)"
  [ -z "${MAC_KIT_EXPORT_DIR:-}" ] && open -R "$dir.zip" 2>/dev/null
  return 0
}

# ---------------------------------------------------------------------------
# 적용
# ---------------------------------------------------------------------------
DRY_RUN=0

run() {
  if [ "$DRY_RUN" = 1 ]; then
    printf '  (미리보기) %s\n' "$*"
  else
    "$@"
  fi
}

fetch_source() {
  local dir="$1" name

  for name in settings.tsv dock-apps.txt dock-folders.txt; do
    if ! curl -fsSL "$RAW/$name" -o "$dir/$name"; then
      if [ "$name" = settings.tsv ]; then
        echo "GitHub에서 presets/macos/settings.tsv 를 받지 못했습니다. 먼저 이전 Mac에서 내보낸 설정을 올려 주세요." >&2
        return 1
      fi
      : > "$dir/$name"
    fi
  done
}

# 바꿀 수 있는 설정 묶음(도메인)을 통째로 .plist 파일로 저장합니다.
# 적용할 때마다 날짜-시간 폴더가 새로 생기므로 이전 백업을 덮어쓰지 않습니다.
BACKUP_DOMAINS="com.apple.dock NSGlobalDomain currentHost:NSGlobalDomain com.apple.universalaccess
com.apple.AppleMultitouchTrackpad com.apple.driver.AppleBluetoothMultitouch.trackpad
com.apple.AppleMultitouchMouse com.apple.driver.AppleBluetoothMultitouch.mouse"

backup_current() {
  local dir domain saved=0 skipped=""

  dir="$BACKUP_ROOT/$(date '+%Y%m%d-%H%M%S')"
  mkdir -p "$dir"

  for domain in $BACKUP_DOMAINS; do
    if prefs export "$domain" "$dir/$domain.plist" 2>/dev/null; then
      saved=$((saved + 1))
    else
      rm -f "$dir/$domain.plist"
      skipped="$skipped $domain"
    fi
  done

  current_wallpaper > "$dir/wallpaper.txt" 2>/dev/null

  note "현재 설정 백업: $dir (${saved}개 묶음)" >&2
  [ -n "$skipped" ] && note "백업 못 함:$skipped (없거나 권한 부족 → 이 항목은 되돌리기 대상에서 빠짐)" >&2

  echo "$dir"
}

do_backup() {
  say "현재 설정 백업"
  backup_current >/dev/null
  echo "되돌리기는 가장 최근 백업을 씁니다. 다른 백업: macos.sh restore \"폴더 경로\""
}

# AirDrop으로 받은 압축 파일(가장 최근 것)을 찾습니다. 같은 이름이 있으면 '... 2.zip'처럼 저장됩니다.
find_local_zip() {
  # AirDrop은 한글 파일명을 자모 분리형(NFD)으로 저장할 수 있어 영문 부분으로만 찾습니다.
  ls -t "$HOME/Downloads"/Mac\ Kit*.zip 2>/dev/null | head -1
}

# 압축 파일 또는 폴더에서 settings.tsv 가 있는 폴더를 꺼냅니다.
unpack_source() {
  local from="$1" work="$2" found

  if [ -d "$from" ]; then
    found="$from"
  elif [ -f "$from" ]; then
    ditto -x -k "$from" "$work/unzipped" 2>/dev/null || { echo "압축을 풀지 못했습니다: $from" >&2; return 1; }
    found="$(dirname "$(find "$work/unzipped" -name settings.tsv -not -path '*/__MACOSX/*' | head -1)")"
  else
    echo "파일이 없습니다: $from" >&2
    return 1
  fi

  if [ ! -f "$found/settings.tsv" ]; then
    echo "settings.tsv 를 찾지 못했습니다: $from" >&2
    return 1
  fi

  printf '%s' "$found"
}

file_url() {
  local LC_ALL=C text="$1" out="" char hex i
  for ((i = 0; i < ${#text}; i++)); do
    char="${text:i:1}"
    case "$char" in
      [a-zA-Z0-9._~/-]) out+="$char" ;;
      *)
        printf -v hex '%d' "'$char"
        printf -v hex '%%%02X' $((hex & 255))
        out+="$hex"
        ;;
    esac
  done
  printf 'file://%s/' "$out"
}

xml_escape() {
  local s="$1"
  s="${s//&/&amp;}"
  s="${s//</&lt;}"
  s="${s//>/&gt;}"
  printf '%s' "$s"
}

tilde_to_home() {
  case "$1" in
    "~/"*) printf '%s/%s' "$HOME" "${1#\~/}" ;;
    *) printf '%s' "$1" ;;
  esac
}

apply_values() {
  local file="$1" section domain key type value flag applied=0 failed=0 manual=() line

  while IFS="$TAB" read -r section domain key type value; do
    case "$section" in
      dock | appearance | input) ;;
      accessibility)
        # macOS 27에서 com.apple.universalaccess 는 터미널(전체 디스크 접근 권한 포함)로도
        # 쓰기가 거부되는 것을 확인했습니다. 값만 보여 주고 직접 설정하도록 안내합니다.
        case "$key" in
          closeViewScrollWheelToggle) manual+=("확대/축소 › 보조 키와 함께 스크롤 동작을 사용하여 확대/축소: $([ "$value" = 1 ] && echo 켬 || echo 끔)") ;;
          mouseDriverCursorSize) manual+=("디스플레이 › 포인터 크기: $value (1 = 기본)") ;;
          *) manual+=("$key = $value") ;;
        esac
        continue
        ;;
      *) continue ;;
    esac

    case "$type" in
      boolean)
        # defaults read 는 1/0 을 출력하지만 write 는 true/false 만 받습니다.
        flag=-bool
        case "$value" in
          1) value=true ;;
          0) value=false ;;
        esac
        ;;
      integer) flag=-int ;;
      float) flag=-float ;;
      string) flag=-string ;;
      *) continue ;;
    esac

    if run prefs write "$domain" "$key" "$flag" "$value" >/dev/null 2>&1; then
      applied=$((applied + 1))
    else
      failed=$((failed + 1))
      note "적용 실패: $domain $key"
    fi
  done < "$file"

  note "설정값 ${applied}개 적용"
  [ "$failed" -gt 0 ] && note "실패 ${failed}개"

  if [ ${#manual[@]} -gt 0 ]; then
    note "손쉬운 사용은 자동 적용이 안 돼요. 시스템 설정 → 손쉬운 사용에서 직접 맞춰 주세요. 이전 Mac 값:"
    for line in "${manual[@]}"; do
      note "  · $line"
    done
  fi
}

# 이전 Mac과 경로가 다르면 같은 이름의 앱을 흔한 위치에서 찾습니다.
find_app() {
  local path="$1" name candidate
  [ -e "$path" ] && { printf '%s' "$path"; return; }

  name="$(basename "$path")"
  # macOS 26부터 Launchpad는 '앱(Apps)'으로 바뀌었습니다.
  [ "$name" = "Launchpad.app" ] && name="Apps.app"

  for candidate in "/Applications/$name" "/System/Applications/$name" \
    "/System/Applications/Utilities/$name" "/Applications/Utilities/$name" \
    "/System/Volumes/Preboot/Cryptexes/App/System/Applications/$name" "$HOME/Applications/$name"; do
    [ -e "$candidate" ] && { printf '%s' "$candidate"; return; }
  done

  printf '%s' "$path"
}

apply_dock_items() {
  local apps="$1" folders="$2" kind path arrangement displayas showas missing=0 added=0

  [ -s "$apps" ] || [ -s "$folders" ] || return

  run defaults write com.apple.dock persistent-apps -array
  run defaults write com.apple.dock persistent-others -array

  while IFS="$TAB" read -r kind path; do
    case "$kind" in
      spacer | small-spacer | flex-spacer)
        run defaults write com.apple.dock persistent-apps -array-add \
          "<dict><key>tile-data</key><dict/><key>tile-type</key><string>$kind-tile</string></dict>"
        ;;
      app)
        path="$(find_app "$(tilde_to_home "$path")")"
        if [ ! -e "$path" ]; then
          note "Dock에서 뺌 (설치 안 됨): $(basename "$path")"
          missing=$((missing + 1))
          continue
        fi
        run defaults write com.apple.dock persistent-apps -array-add \
          "<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>$(xml_escape "$(file_url "$path")")</string><key>_CFURLStringType</key><integer>15</integer></dict></dict><key>tile-type</key><string>file-tile</string></dict>"
        added=$((added + 1))
        ;;
    esac
  done < "$apps"

  while IFS="$TAB" read -r kind path arrangement displayas showas; do
    [ "$kind" = folder ] || continue
    path="$(tilde_to_home "$path")"
    [ -d "$path" ] || mkdir -p "$path" 2>/dev/null || continue

    run defaults write com.apple.dock persistent-others -array-add \
      "<dict><key>tile-data</key><dict><key>arrangement</key><integer>${arrangement:-1}</integer><key>displayas</key><integer>${displayas:-0}</integer><key>showas</key><integer>${showas:-0}</integer><key>file-data</key><dict><key>_CFURLString</key><string>$(xml_escape "$(file_url "$path")")</string><key>_CFURLStringType</key><integer>15</integer></dict><key>file-type</key><integer>2</integer></dict><key>tile-type</key><string>directory-tile</string></dict>"
  done < "$folders"

  if [ "$missing" -gt 0 ]; then
    note "Dock 고정 앱 ${added}개 적용 · 설치 안 된 앱 ${missing}개 제외"
  else
    note "Dock 고정 앱 ${added}개 적용"
  fi
}

apply_wallpaper() {
  local file="$1" source_dir="$2" remote="$3" kind value target

  IFS="$TAB" read -r _ kind value <<< "$(grep "^wallpaper$TAB" "$file" | tail -1)"
  [ -n "${kind:-}" ] || return

  case "$kind" in
    system) target="$value" ;;
    file)
      target="$WALLPAPER_DIR/$value"
      if [ "$DRY_RUN" = 0 ]; then
        mkdir -p "$WALLPAPER_DIR"
        if [ "$remote" = 1 ]; then
          curl -fsSL "$RAW/$value" -o "$target" || return
        else
          cp "$source_dir/$value" "$target" || return
        fi
      fi
      ;;
    *) return ;;
  esac

  if [ "$DRY_RUN" = 0 ] && [ ! -f "$target" ]; then
    note "배경화면 파일 없음: $target"
    return
  fi

  run osascript -e "tell application \"System Events\" to tell every desktop to set picture to POSIX file \"$target\"" >/dev/null \
    && note "배경화면 적용" \
    || note "배경화면 적용 실패 (System Events 권한 확인)"
}

# 설정 출처 우선순위
#   1. --from 으로 지정한 압축 파일·폴더
#   2. 다운로드 폴더의 'Mac Kit 설정*.zip' (AirDrop으로 받은 파일, 가장 최근 것)
#   3. GitHub 저장소 presets/macos/  (--github 로 강제)
do_apply() {
  local from="" use_github=0 no_backup=0 remote=1 work source label

  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run) DRY_RUN=1 ;;
      --from) from="${2:-}"; shift ;;
      --github) use_github=1 ;;
      --no-backup) no_backup=1 ;;
    esac
    shift
  done

  work="$(mktemp -d)"

  if [ -z "$from" ] && [ "$use_github" = 0 ]; then
    from="$(find_local_zip)"
  fi

  if [ -n "$from" ]; then
    remote=0
    source="$(unpack_source "${from%/}" "$work")" || return 1
    cp "$source/settings.tsv" "$work/"
    cp "$source/dock-apps.txt" "$work/" 2>/dev/null || : > "$work/dock-apps.txt"
    cp "$source/dock-folders.txt" "$work/" 2>/dev/null || : > "$work/dock-folders.txt"
    label="$from"
  else
    source="$work"
    fetch_source "$work" || return 1
    label="GitHub $OWNER/$REPO presets/macos"
  fi

  say "macOS 설정 적용$([ "$DRY_RUN" = 1 ] && echo ' (미리보기)')"
  note "가져올 설정: $label"
  sed -n '2p' "$work/settings.tsv" | sed 's/^# /  내보낸 Mac: /'

  if [ "$DRY_RUN" = 0 ] && [ "$no_backup" = 0 ]; then
    backup_current >/dev/null
  fi

  apply_values "$work/settings.tsv"
  apply_dock_items "$work/dock-apps.txt" "$work/dock-folders.txt"
  apply_wallpaper "$work/settings.tsv" "$source" "$remote"

  if [ "$DRY_RUN" = 0 ]; then
    killall Dock 2>/dev/null
    killall SystemUIServer 2>/dev/null
  fi

  rm -rf "$work"

  say "완료"
  echo "아이콘 스타일은 Dock에만 바로 반영돼요. 나머지 앱·런치패드는 시스템 설정 → 외관 → 아이콘 및 위젯 스타일에서 한 번 다시 골라 주세요."
  echo "되돌리기: /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/$OWNER/$REPO/$BRANCH/macos.sh)\" -- restore"
}

# ---------------------------------------------------------------------------
# 되돌리기
# ---------------------------------------------------------------------------
do_restore() {
  local dir="${1:-}" file domain wallpaper removed backup_keys key

  if [ -z "$dir" ]; then
    dir="$(ls -1d "$BACKUP_ROOT"/*/ 2>/dev/null | sort | tail -1)"
  fi

  dir="${dir%/}"

  if [ -z "$dir" ] || [ ! -d "$dir" ]; then
    echo "백업이 없습니다: $BACKUP_ROOT" >&2
    return 1
  fi

  say "되돌리기 ← $dir"

  for file in "$dir"/*.plist; do
    [ -f "$file" ] || continue
    domain="$(basename "$file" .plist)"

    # import 는 백업에 있는 값만 덮어씁니다. 적용 때 새로 생긴 값(백업에 없는 키)은 먼저 지웁니다.
    removed=0
    backup_keys="$(defaults read "${file%.plist}" 2>/dev/null | sed -nE 's/^    ("([^"]+)"|([^ "=]+)) = .*/\2\3/p')"
    while IFS= read -r key; do
      [ -z "$key" ] && continue
      if ! printf '%s\n' "$backup_keys" | grep -qxF -- "$key"; then
        prefs delete "$domain" "$key" 2>/dev/null && removed=$((removed + 1))
      fi
    done <<< "$(list_keys "$domain")"

    if prefs import "$domain" "$file" 2>/dev/null; then
      note "복원: $domain (새로 생긴 값 ${removed}개 삭제)"
    else
      note "복원 실패: $domain"
    fi
  done

  wallpaper="$(cat "$dir/wallpaper.txt" 2>/dev/null)"
  if [ -n "$wallpaper" ] && [ -f "$wallpaper" ]; then
    osascript -e "tell application \"System Events\" to tell every desktop to set picture to POSIX file \"$wallpaper\"" >/dev/null 2>&1
  fi

  killall Dock 2>/dev/null
  killall SystemUIServer 2>/dev/null

  say "완료 · 일부 설정은 로그아웃 후 완전히 돌아와요"
}

# ---------------------------------------------------------------------------
if [ "$(uname)" != "Darwin" ]; then
  echo "macOS에서만 실행할 수 있습니다." >&2
  exit 1
fi

command="${1:-}"
[ $# -gt 0 ] && shift

case "$command" in
  export) do_export ;;
  backup) do_backup ;;
  apply) do_apply "$@" ;;
  restore) do_restore "$@" ;;
  *)
    echo "사용법: macos.sh export | apply [--dry-run] [--from 압축파일·폴더] [--github] | backup | restore [백업 폴더]" >&2
    exit 1
    ;;
esac
