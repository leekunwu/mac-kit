#!/bin/bash
# Mac Kit 원라인 설치 스크립트
#
#   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/leekunwu/mac-kit/main/setup.sh)" -- \
#     --presets steermouse,vorssaint  steermouse vorssaint iina
#
# 1. Homebrew가 없으면 공식 설치 스크립트로 설치합니다.
# 2. 인자로 받은 cask를 설치합니다. 이미 설치된 앱은 건너뜁니다.
# 3. --presets 로 받은 폴더의 프리셋 파일을 ~/Downloads/Mac Kit 프리셋/ 에 내려받습니다.
# 4. --macos 가 있으면 이전 Mac에서 내보낸 macOS 설정을 적용합니다. (macos.sh)
#    실제 설정 가져오기는 각 앱에서 직접 진행합니다.

set -u

OWNER="leekunwu"
REPO="mac-kit"
BRANCH="main"
DEST="${MAC_KIT_DEST:-$HOME/Downloads/Mac Kit 프리셋}"

casks=()
presets=""
macos=0

while [ $# -gt 0 ]; do
  case "$1" in
    --presets) presets="${2:-}"; shift 2 ;;
    --presets=*) presets="${1#*=}"; shift ;;
    --macos) macos=1; shift ;;
    --) shift ;;
    *) casks+=("$1"); shift ;;
  esac
done

urlencode() {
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
  printf '%s' "$out"
}

say() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }

if [ "$(uname)" != "Darwin" ]; then
  echo "macOS에서만 실행할 수 있습니다." >&2
  exit 1
fi

# --- Homebrew --------------------------------------------------------------
if ! command -v brew >/dev/null 2>&1; then
  for candidate in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [ -x "$candidate" ] && eval "$("$candidate" shellenv)" && break
  done
fi

if [ ${#casks[@]} -gt 0 ] && ! command -v brew >/dev/null 2>&1; then
  say "Homebrew 설치"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || exit 1

  for candidate in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [ -x "$candidate" ] && eval "$("$candidate" shellenv)" && break
  done

  if ! command -v brew >/dev/null 2>&1; then
    echo "Homebrew를 찾지 못했습니다. 터미널을 새로 연 뒤 다시 실행하세요." >&2
    exit 1
  fi
fi

# --- 앱 설치 ----------------------------------------------------------------
installed=()
skipped=()
failed=()

if [ ${#casks[@]} -gt 0 ]; then
  say "Homebrew 업데이트"
  brew update

  for cask in "${casks[@]}"; do
    name="${cask##*/}"

    if brew list --cask "$name" >/dev/null 2>&1; then
      skipped+=("$name")
      continue
    fi

    say "설치: $name"
    if brew install --cask "$cask"; then
      installed+=("$name")
    else
      failed+=("$name")
    fi
  done
fi

# --- 프리셋 ------------------------------------------------------------------
downloaded=0

if [ -n "$presets" ]; then
  say "프리셋 내려받기 → $DEST"

  tree="$(curl -fsSL "https://api.github.com/repos/$OWNER/$REPO/git/trees/$BRANCH?recursive=1")"

  if [ -z "$tree" ]; then
    echo "프리셋 목록을 불러오지 못했습니다. (GitHub API 제한일 수 있습니다)" >&2
  else
    paths="$(printf '%s' "$tree" | tr -d '\n' \
      | grep -o '"path": *"presets/[^"]*", *"mode": *"[0-9]*", *"type": *"blob"' \
      | sed -E 's/^"path": *"([^"]*)".*/\1/')"

    IFS=',' read -r -a folders <<< "$presets"

    for folder in "${folders[@]}"; do
      [ -z "$folder" ] && continue

      while IFS= read -r path; do
        [ -z "$path" ] && continue
        relative="${path#presets/}"

        case "/$relative" in */.*) continue ;; esac

        target="$DEST/$relative"
        mkdir -p "$(dirname "$target")"

        encoded="$(urlencode "$path")"

        if curl -fsSL "https://raw.githubusercontent.com/$OWNER/$REPO/$BRANCH/$encoded" -o "$target"; then
          echo "  ⤓ $relative"
          downloaded=$((downloaded + 1))
        else
          echo "  ✕ $relative" >&2
        fi
      done <<< "$(printf '%s\n' "$paths" | grep -F "presets/$folder/")"
    done
  fi
fi

# --- macOS 설정 --------------------------------------------------------------
# 앱 설치 뒤에 적용해야 Dock 고정 앱이 물음표로 남지 않습니다.
macos_status=""

if [ "$macos" = 1 ]; then
  if /bin/bash -c "$(curl -fsSL "https://raw.githubusercontent.com/$OWNER/$REPO/$BRANCH/macos.sh")" -- apply; then
    macos_status="적용됨 (되돌리기: macos.sh restore)"
  else
    macos_status="실패"
  fi
fi

# --- 요약 --------------------------------------------------------------------
say "완료"
[ ${#installed[@]} -gt 0 ] && echo "설치: ${installed[*]}"
[ ${#skipped[@]} -gt 0 ] && echo "이미 설치됨: ${skipped[*]}"
[ ${#failed[@]} -gt 0 ] && echo "실패: ${failed[*]}"
[ -n "$macos_status" ] && echo "macOS 설정: $macos_status"

if [ "$downloaded" -gt 0 ]; then
  echo "프리셋 ${downloaded}개: $DEST"
  echo "각 앱에서 설정 가져오기를 진행하세요. .txt 파일은 직접 따라 설정하는 안내입니다."
  [ -z "${MAC_KIT_DEST:-}" ] && open "$DEST" 2>/dev/null
fi

[ ${#failed[@]} -eq 0 ]
