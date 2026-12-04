#!/usr/bin/env bash
set -euo pipefail

# Idempotent installer, updater, and uninstaller for doom-code
# across Antigravity, Claude Code, Cursor, and Codex.

TARGETS="all"
UNINSTALL=0
SKIP_RULES=0
DRY_RUN=0
HOME_ROOT="${HOME}"

usage() {
  cat <<'EOF'
Usage: ./scripts/sync.sh [options]
  --target <list>    Comma-separated targets: all, antigravity, claude, cursor, codex (default: all)
  --uninstall        Remove doom-code files and anchored routing blocks
  --skip-rules       Skip modifying CLAUDE.md / AGENTS.md routing blocks
  --dry-run          Preview actions without modifying files
  --home-root <dir>  Override target home directory (default: $HOME)
  -h, --help         Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target) TARGETS="$2"; shift 2 ;;
    --uninstall) UNINSTALL=1; shift ;;
    --skip-rules) SKIP_RULES=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    --home-root) HOME_ROOT="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PLUGIN_SRC="${REPO_ROOT}/plugins/doom-code"
SKILL_SRC="${PLUGIN_SRC}/skills/doom-code"
RULE_SRC="${PLUGIN_SRC}/rules/AGENTS.md"

extract_version() {
  grep -m1 '"version"' "$1" | sed -E 's/.*"version"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/'
}

V_AGY="$(extract_version "${PLUGIN_SRC}/plugin.json")"
V_CLAUDE="$(extract_version "${PLUGIN_SRC}/.claude-plugin/plugin.json")"
V_MARKET="$(extract_version "${REPO_ROOT}/.claude-plugin/marketplace.json")"

if [[ -z "${V_AGY}" || "${V_AGY}" != "${V_CLAUDE}" || "${V_AGY}" != "${V_MARKET}" ]]; then
  echo "Version mismatch across manifests: plugin.json=${V_AGY}, .claude-plugin/plugin.json=${V_CLAUDE}, marketplace.json=${V_MARKET}" >&2
  exit 1
fi
VERSION="${V_AGY}"

sync_dir() {
  local src="$1" dst="$2" label="$3"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[DRY-RUN] Sync ${label} -> ${dst}"
    return
  fi
  mkdir -p "$(dirname "${dst}")"
  rm -rf "${dst}"
  cp -R "${src}" "${dst}"
  echo "[OK] Synced ${label} -> ${dst}"
}

remove_dir() {
  local dst="$1" label="$2"
  if [[ ! -e "${dst}" && ! -L "${dst}" ]]; then
    echo "[SKIP] ${label} not found at ${dst}"
    return
  fi
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[DRY-RUN] Remove ${label} -> ${dst}"
    return
  fi
  rm -rf "${dst}"
  echo "[OK] Removed ${label} -> ${dst}"
}

upsert_rule_block() {
  local rule_file="$1"
  local tmp_block tmp_out
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[DRY-RUN] Upsert anchored rule block in ${rule_file} (v${VERSION})"
    return
  fi
  mkdir -p "$(dirname "${rule_file}")"
  tmp_block="$(mktemp)"
  tmp_out="$(mktemp)"
  {
    echo "<!-- doom-code:start v${VERSION} -->"
    cat "${RULE_SRC}"
    echo "<!-- doom-code:end -->"
  } > "${tmp_block}"

  if [[ ! -f "${rule_file}" ]]; then
    cp "${tmp_block}" "${rule_file}"
    rm -f "${tmp_block}" "${tmp_out}"
    echo "[OK] Created ${rule_file} with doom-code v${VERSION} routing rule"
    return
  fi

  if grep -q '<!-- doom-code:start' "${rule_file}"; then
    awk -v block_file="${tmp_block}" '
      BEGIN { in_block = 0; replaced = 0 }
      /<!-- doom-code:start/ && !replaced {
        while ((getline line < block_file) > 0) print line
        close(block_file)
        in_block = 1
        replaced = 1
        next
      }
      in_block && /<!-- doom-code:end -->/ {
        in_block = 0
        next
      }
      !in_block { print }
    ' "${rule_file}" > "${tmp_out}"
    mv "${tmp_out}" "${rule_file}"
    rm -f "${tmp_block}"
    echo "[OK] Updated doom-code v${VERSION} routing block in ${rule_file}"
  else
    {
      cat "${rule_file}"
      echo ""
      cat "${tmp_block}"
    } > "${tmp_out}"
    mv "${tmp_out}" "${rule_file}"
    rm -f "${tmp_block}"
    echo "[OK] Appended doom-code v${VERSION} routing block to ${rule_file}"
  fi
}

remove_rule_block() {
  local rule_file="$1"
  local tmp_out
  if [[ ! -f "${rule_file}" ]]; then
    echo "[SKIP] Rule file not found: ${rule_file}"
    return
  fi
  if ! grep -q '<!-- doom-code:start' "${rule_file}"; then
    echo "[SKIP] No doom-code block in ${rule_file}"
    return
  fi
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[DRY-RUN] Remove doom-code routing block from ${rule_file}"
    return
  fi
  tmp_out="$(mktemp)"
  awk '
    BEGIN { in_block = 0 }
    /<!-- doom-code:start/ { in_block = 1; next }
    in_block && /<!-- doom-code:end -->/ { in_block = 0; next }
    !in_block { print }
  ' "${rule_file}" > "${tmp_out}"

  if [[ -z "$(tr -d '[:space:]' < "${tmp_out}")" ]]; then
    rm -f "${tmp_out}" "${rule_file}"
    echo "[OK] Removed empty rule file ${rule_file} after stripping doom-code block"
  else
    mv "${tmp_out}" "${rule_file}"
    echo "[OK] Stripped doom-code block from ${rule_file} (preserved existing user rules)"
  fi
}

if [[ "${TARGETS}" == "all" ]]; then
  TARGET_LIST=("antigravity" "claude" "cursor" "codex")
else
  IFS=',' read -r -a TARGET_LIST <<< "${TARGETS}"
fi

MODE="install/update"
[[ "${UNINSTALL}" -eq 1 ]] && MODE="uninstall"
echo "doom-code sync v${VERSION} | mode=${MODE} | targets=${TARGET_LIST[*]} | home=${HOME_ROOT}"

for t in "${TARGET_LIST[@]}"; do
  case "${t}" in
    antigravity)
      dst="${HOME_ROOT}/.gemini/config/plugins/doom-code"
      if [[ "${UNINSTALL}" -eq 1 ]]; then
        remove_dir "${dst}" "Antigravity plugin"
      else
        sync_dir "${PLUGIN_SRC}" "${dst}" "Antigravity plugin (includes rules/AGENTS.md)"
      fi
      ;;
    claude)
      dst_skill="${HOME_ROOT}/.claude/skills/doom-code"
      dst_rule="${HOME_ROOT}/.claude/CLAUDE.md"
      if [[ "${UNINSTALL}" -eq 1 ]]; then
        remove_dir "${dst_skill}" "Claude Code skill"
        [[ "${SKIP_RULES}" -eq 0 ]] && remove_rule_block "${dst_rule}"
      else
        sync_dir "${SKILL_SRC}" "${dst_skill}" "Claude Code skill"
        [[ "${SKIP_RULES}" -eq 0 ]] && upsert_rule_block "${dst_rule}"
      fi
      ;;
    cursor)
      dst_skill="${HOME_ROOT}/.cursor/skills/doom-code"
      dst_rule="${HOME_ROOT}/.cursor/AGENTS.md"
      if [[ "${UNINSTALL}" -eq 1 ]]; then
        remove_dir "${dst_skill}" "Cursor skill"
        [[ "${SKIP_RULES}" -eq 0 ]] && remove_rule_block "${dst_rule}"
      else
        sync_dir "${SKILL_SRC}" "${dst_skill}" "Cursor skill"
        [[ "${SKIP_RULES}" -eq 0 ]] && upsert_rule_block "${dst_rule}"
      fi
      ;;
    codex)
      dst_skill="${HOME_ROOT}/.codex/skills/doom-code"
      dst_rule="${HOME_ROOT}/.codex/AGENTS.md"
      if [[ "${UNINSTALL}" -eq 1 ]]; then
        remove_dir "${dst_skill}" "Codex skill"
        [[ "${SKIP_RULES}" -eq 0 ]] && remove_rule_block "${dst_rule}"
      else
        sync_dir "${SKILL_SRC}" "${dst_skill}" "Codex skill"
        [[ "${SKIP_RULES}" -eq 0 ]] && upsert_rule_block "${dst_rule}"
      fi
      ;;
    *)
      echo "Unsupported target: ${t}" >&2
      exit 1
      ;;
  esac
done
