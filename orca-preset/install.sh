#!/usr/bin/env bash
set -euo pipefail

# Cài đặt workmux + bộ cấu hình Orca-style (tmux sidebar, dashboard chia đôi, launcher `wm`).
# An toàn khi chạy lại: file cũ khác nội dung sẽ được backup với đuôi .bak.<timestamp>.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=false
SKIP_HOOKS=false
SKIP_BINARY=false
WORKTREE_DIR="${WM_WORKTREE_DIR:-}"
INSTALL_DIR="${WM_INSTALL_DIR:-}"
LINK_DIR="${HOME}/.local/bin"
CLEANUP_DIRS=()
cleanup() {
  local d
  for d in "${CLEANUP_DIRS[@]:-}"; do
    [[ -n "$d" ]] && rm -rf "$d"
  done
}
trap cleanup EXIT

usage() {
  cat <<'EOF'
Usage: ./orca-preset/install.sh [OPTIONS]

Options:
  --worktree-dir <path>  Thư mục gom worktree (mặc định: ~/externaldata/.workmux/{project} nếu có, else ~/.workmux/{project})
  --install-dir <path>   Thư mục chứa binary workmux và wm (mặc định: ~/externaldata/.local/bin nếu có, else ~/.local/bin)
  --skip-binary          Bỏ qua bước tải binary workmux (chỉ cài config + wm)
  --skip-hooks           Bỏ qua bước chạy `workmux setup --hooks`
  --dry-run              Chỉ in các bước sẽ thực hiện, không sửa file
  -h, --help             Hiện hướng dẫn
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --worktree-dir)
      WORKTREE_DIR="$2"
      shift 2
      ;;
    --install-dir)
      INSTALL_DIR="$2"
      shift 2
      ;;
    --skip-binary)
      SKIP_BINARY=true
      shift
      ;;
    --skip-hooks)
      SKIP_HOOKS=true
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$WORKTREE_DIR" ]]; then
  if [[ -d "${HOME}/externaldata" ]]; then
    WORKTREE_DIR="${HOME}/externaldata/.workmux/{project}__worktrees"
  else
    WORKTREE_DIR="${HOME}/.workmux/{project}__worktrees"
  fi
fi

if [[ -z "$INSTALL_DIR" ]]; then
  if [[ -d "${HOME}/externaldata" ]]; then
    INSTALL_DIR="${HOME}/externaldata/.local/bin"
  else
    INSTALL_DIR="${HOME}/.local/bin"
  fi
fi

DEFAULT_SHELL="$(command -v zsh || echo "${SHELL:-/bin/bash}")"
TS="$(date +%Y%m%d-%H%M%S)"

run_or_echo() {
  if $DRY_RUN; then
    echo "[dry-run] $*"
  else
    "$@"
  fi
}

install_with_backup() {
  local src="$1"
  local dst="$2"
  local mode="${3:-644}"
  if [[ -f "$dst" ]] && cmp -s "$src" "$dst"; then
    echo "OK (unchanged): $dst"
    return 0
  fi
  if $DRY_RUN; then
    [[ -f "$dst" ]] && echo "[dry-run] backup $dst -> ${dst}.bak.${TS}"
    echo "[dry-run] install $src -> $dst (mode $mode)"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  if [[ -f "$dst" ]]; then
    cp -p "$dst" "${dst}.bak.${TS}"
    echo "Backed up: ${dst}.bak.${TS}"
  fi
  install -m "$mode" "$src" "$dst"
  echo "Installed: $dst"
}

install_workmux_binary() {
  if $SKIP_BINARY; then
    return 0
  fi
  if command -v workmux >/dev/null 2>&1; then
    echo "OK (already installed): $(command -v workmux) ($(workmux --version 2>/dev/null || echo unknown))"
    return 0
  fi

  local os arch tag asset base_url tmp_dl
  case "$(uname -s)" in
    Linux) os="linux" ;;
    Darwin) os="darwin" ;;
    *)
      echo "Unsupported OS: $(uname -s). Please install workmux manually." >&2
      exit 1
      ;;
  esac
  case "$(uname -m)" in
    x86_64|amd64) arch="amd64" ;;
    arm64|aarch64) arch="arm64" ;;
    *)
      echo "Unsupported architecture: $(uname -m). Please install workmux manually." >&2
      exit 1
      ;;
  esac

  asset="workmux-${os}-${arch}"
  if $DRY_RUN; then
    echo "[dry-run] download latest ${asset}.tar.gz from raine/workmux -> ${INSTALL_DIR}/workmux"
    echo "[dry-run] symlink ${LINK_DIR}/workmux -> ${INSTALL_DIR}/workmux"
    return 0
  fi

  command -v curl >/dev/null 2>&1 || { echo "Missing required command: curl" >&2; exit 1; }
  tag="$(curl -fsSL https://api.github.com/repos/raine/workmux/releases/latest | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
  [[ -n "$tag" ]] || { echo "Failed to resolve latest workmux release tag." >&2; exit 1; }
  base_url="https://github.com/raine/workmux/releases/download/${tag}"

  tmp_dl="$(mktemp -d "${TMPDIR:-/tmp}/workmux-install.XXXXXX")"
  CLEANUP_DIRS+=("$tmp_dl")

  echo "Downloading workmux ${tag} (${asset})..."
  curl -fsSL "${base_url}/${asset}.tar.gz" -o "${tmp_dl}/${asset}.tar.gz"
  curl -fsSL "${base_url}/${asset}.sha256" -o "${tmp_dl}/${asset}.sha256"
  if command -v sha256sum >/dev/null 2>&1; then
    (cd "$tmp_dl" && sha256sum -c "${asset}.sha256")
  elif command -v shasum >/dev/null 2>&1; then
    (cd "$tmp_dl" && shasum -a 256 -c "${asset}.sha256")
  fi
  tar -xzf "${tmp_dl}/${asset}.tar.gz" -C "$tmp_dl"
  mkdir -p "$INSTALL_DIR" "$LINK_DIR"
  install -m 755 "${tmp_dl}/workmux" "${INSTALL_DIR}/workmux"
  if [[ "$INSTALL_DIR" != "$LINK_DIR" ]]; then
    ln -sfn "${INSTALL_DIR}/workmux" "${LINK_DIR}/workmux"
  fi
  echo "Installed workmux ${tag} -> ${INSTALL_DIR}/workmux"
}

main() {
  local tmp_cfg
  tmp_cfg="$(mktemp -d "${TMPDIR:-/tmp}/workmux-preset.XXXXXX")"
  CLEANUP_DIRS+=("$tmp_cfg")

  echo "=== Workmux Orca-style Preset Installer ==="
  echo "  INSTALL_DIR  : ${INSTALL_DIR}"
  echo "  LINK_DIR     : ${LINK_DIR}"
  echo "  WORKTREE_DIR : ${WORKTREE_DIR}"
  echo "  DEFAULT_SHELL: ${DEFAULT_SHELL}"

  install_workmux_binary

  # 1. Global workmux config
  sed "s|__WORKTREE_DIR__|${WORKTREE_DIR}|g" "${SCRIPT_DIR}/config.yaml" > "${tmp_cfg}/config.yaml"
  install_with_backup "${tmp_cfg}/config.yaml" "${HOME}/.config/workmux/config.yaml" 644

  # 2. tmux config (Catppuccin Mocha + no-prefix Alt shortcuts)
  sed "s|__DEFAULT_SHELL__|${DEFAULT_SHELL}|g" "${SCRIPT_DIR}/tmux.conf" > "${tmp_cfg}/tmux.conf"
  install_with_backup "${tmp_cfg}/tmux.conf" "${HOME}/.tmux.conf" 644

  # 3. `wm` launcher
  install_with_backup "${SCRIPT_DIR}/wm" "${INSTALL_DIR}/wm" 755
  if [[ "$INSTALL_DIR" != "$LINK_DIR" ]]; then
    run_or_echo mkdir -p "$LINK_DIR"
    run_or_echo ln -sfn "${INSTALL_DIR}/wm" "${LINK_DIR}/wm"
    $DRY_RUN || echo "Linked: ${LINK_DIR}/wm -> ${INSTALL_DIR}/wm"
  fi

  # 4. Agent status tracking hooks
  if ! $SKIP_HOOKS && command -v workmux >/dev/null 2>&1; then
    run_or_echo workmux setup --hooks
  fi

  # 5. Reload tmux if already running
  if command -v tmux >/dev/null 2>&1 && tmux list-sessions >/dev/null 2>&1; then
    run_or_echo tmux source-file "${HOME}/.tmux.conf"
    $DRY_RUN || echo "Reloaded live tmux config."
  fi

  cat <<'EOF'

Done! Quick start:
  cd <any-git-repo>
  wm                  # Mở workspace tmux + tự bật sidebar trái
  wm feat-abc         # Tạo worktree mới + agent + chia pane
  wm fix-xyz -a codex # Tạo worktree với Codex
  wm dash             # Mở Dashboard TUI chia đôi

Shortcuts inside tmux (không cần Ctrl+b):
  Alt+b               Bật/tắt sidebar trái
  Alt+d               Popup Dashboard TUI
  Alt+n               Tạo nhanh worktree mới
  Alt+a               Nhảy về agent gần nhất
  Alt+Arrows / 1..9   Chuyển pane / chuyển tab
EOF
}

main "$@"
