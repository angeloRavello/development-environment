#!/usr/bin/env bash
# PREREQUISITE step for Linux. Runs under plain bash - nothing else is
# guaranteed to exist yet on a brand new machine.
#
# Its ONLY job is to get PowerShell 7 (pwsh) installed (no sudo/root). It
# does NOT run the tool installs: when it finishes, open a NEW terminal (so
# the updated PATH is picked up) and run main.ps1 - `pwsh ./main.ps1` for
# the interactive menu, or `pwsh ./main.ps1 -All` for everything. main.ps1
# assumes pwsh7 and is the single script (shared with Windows) that
# installs the tools, with no external orchestration tool involved.
#
# Lives at the repo root, so the repo root is simply this script's own
# directory.
#
# This script is intentionally self-contained (no shared common.sh) for the
# same reason prereq.ps1 doesn't dot-source common.ps1: it has to run before
# pwsh7 exists, so it can't reuse the pwsh7-only helpers. Duplicating this
# one small "download+extract pwsh7" block (and a matching small log
# function) is the one deliberate piece of duplication in this repo;
# everything past this point lives in exactly one place (main.ps1 +
# every tool's install.ps1, all pwsh7).
set -euo pipefail

# Same "[yyyy-MM-dd HH:mm:ss.fff] [LEVEL] [tag] message" format (and same
# WARN=yellow/ERROR=red coloring) every other script in this repo uses
# (lib/common.ps1's Write-Log) - duplicated here in its own tiny form
# since this script can't dot-source common.ps1 (see the header comment
# above for why). Requires GNU date (%3N for milliseconds), which ships by
# default on Ubuntu.
log() {
  local level="INFO" message color="" reset=""
  if [ "$#" -ge 2 ]; then level="$1"; message="$2"; else message="$1"; fi
  case "$level" in
    WARN)  color='\033[0;33m' ;;
    ERROR) color='\033[0;31m' ;;
  esac
  [ -n "$color" ] && reset='\033[0m'
  # To stderr, always: get_config_value / resolve_configured_path return
  # their result on stdout via command substitution, so any log line that
  # went to stdout would be swallowed into that captured value instead of
  # reaching the terminal - which is exactly how a fatal "looks like a
  # Windows path" error from resolve_configured_path used to vanish, the
  # script just exiting 1 with no message.
  printf '%b[%s] [%-5s] [prereq] %s%b\n' "$color" "$(date '+%Y-%m-%d %H:%M:%S.%3N')" "$level" "$message" "$reset" >&2
}

log "Running under bash $BASH_VERSION (pwsh7 is not installed yet)"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$SCRIPT_DIR"
log "Dotfiles repo: $REPO_ROOT"

# --- Step 0: <repo root>/application.properties - interactive configuration -
# Same file main.ps1 reads later via Get-BootstrapPaths - parsed here with
# grep/cut since pwsh7 doesn't exist yet to use the PowerShell-side parser.
#
# Keys use a "<SECTION>__<KEY>" form; this script reads/asks only the LINUX__
# section (DOWNLOADS_DIR, INSTALL_DIR, BACKUP_DIR) plus GIT__NAME/GIT__EMAIL/GIT__SSL_VERIFY and JAVA__VERSIONS/JAVA__DEFAULT.
# ALL EIGHT are required (non-empty) - main.ps1 refuses to run otherwise. Two more
# keys, JAVA__LOCAL_PATHS and MAVEN__LOCAL_PATH, are OPTIONAL (may be empty or absent).
# When non-empty each path must exist and hold bin/java(.exe) / bin/mvn(.cmd); no
# versions are detected here (java/install.ps1 and maven/install.ps1 do that).
# A third optional key, FOLDER__SHORTCUTS, only has its path SHAPES validated here
# (absolute Linux path or "~"); yazi/install.ps1 skips folders that don't exist.
# A fourth optional key, CORPORATE__RESTRICTED, is true or false (empty = false):
# true marks a corporate machine (antivirus/EDR, restricted permissions) where
# WezTerm is not installed and is removed by its stage instead.
# Each path is an absolute Linux path (e.g. "/opt/tools/download") or a
# relative fragment joined with $HOME - see application.properties.sample.
#
# Interactive session (stdin is a terminal):
#   - file missing: ask for the eight values (Enter = the [default] shown),
#     then GENERATE the file: header + only the LINUX__ block + GIT__ block + JAVA__ block;
#   - file present: any missing/empty/invalid required key is asked first;
#     then the resolved settings are shown with "Use these settings?
#     [Y/n/e]" (e = edit: same questions, current values as defaults). The
#     file is always rebuilt from the known keys, so other-OS/unknown keys
#     are dropped (announced first) and the result is exactly one OS block.
# Non-interactive: no prompts - the file is generated with the sample's
# defaults when missing (empty git identity), an existing one is left
# untouched (WARN if it has other-OS/unknown keys), and the script FAILS
# listing the required keys still empty.
# Test hook: DEVENV_FORCE_INTERACTIVE=1 forces the interactive path even
# with piped stdin (used to script answers in tests).
CONFIG_FILE="$REPO_ROOT/application.properties"
SAMPLE_FILE="$REPO_ROOT/application.properties.sample"
PATH_KEYS="LINUX__DOWNLOADS_DIR LINUX__INSTALL_DIR LINUX__BACKUP_DIR"
REQUIRED_KEYS="$PATH_KEYS GIT__NAME GIT__EMAIL GIT__SSL_VERIFY JAVA__VERSIONS JAVA__DEFAULT"
# The ONLY keys allowed to be empty/absent: local JDK homes (";"-separated), a
# local Maven home (empty = download them with mise instead) and FOLDER__SHORTCUTS
# (";"-separated folders for yazi's "g 1".."g 9"; empty = no shortcuts).
# CORPORATE__RESTRICTED is optional too: true/false, empty = false.
OPTIONAL_KEYS="JAVA__LOCAL_PATHS MAVEN__LOCAL_PATH FOLDER__SHORTCUTS CORPORATE__RESTRICTED"
ALL_KEYS="$REQUIRED_KEYS $OPTIONAL_KEYS"

local_paths_error() {
  # $1 = key, $2 = value. Prints an error message when the OPTIONAL value is
  # non-empty and any ";"-separated path is not an existing absolute Linux
  # path holding bin/java (JAVA__LOCAL_PATHS) or bin/mvn (MAVEN__LOCAL_PATH).
  # Prints nothing when fine. Versions are NOT detected here.
  local key="$1" value="$2" exe="mvn" part p
  [ "$key" = "JAVA__LOCAL_PATHS" ] && exe="java"
  local IFS=';'
  for part in $value; do
    p="${part#"${part%%[![:space:]]*}"}"; p="${p%"${p##*[![:space:]]}"}"
    p="${p#\"}"; p="${p%\"}"
    [ -n "$p" ] || continue
    case "$p" in
      [A-Za-z]:'\'*|[A-Za-z]:/*|'\\'*|[A-Za-z]:*) printf "'%s' looks like a Windows path. Use an absolute Linux path (e.g. /opt/jdk-21)." "$p"; return 0 ;;
      /*) ;;
      *) printf "'%s' must be an absolute path (starting with /)." "$p"; return 0 ;;
    esac
    if [ ! -d "$p" ]; then printf "'%s' does not exist or is not a folder." "$p"; return 0; fi
    if [ ! -f "$p/bin/$exe" ]; then printf "'%s' has no bin/%s - it is not a valid home." "$p" "$exe"; return 0; fi
  done
}

shortcuts_error() {
  # $1 = a FOLDER__SHORTCUTS value. Prints an error message when it is non-empty
  # and any ";"-separated entry is not "~", "~/..." or an absolute Linux path.
  # Prints nothing when fine. Existence is NOT checked.
  local part p
  local IFS=';'
  for part in $1; do
    p="${part#"${part%%[![:space:]]*}"}"; p="${p%"${p##*[![:space:]]}"}"
    p="${p#\"}"; p="${p%\"}"
    [ -n "$p" ] || continue
    case "$p" in
      '~'|'~/'*|/*) ;;
      [A-Za-z]:*|'\'*) printf "'%s' looks like a Windows path. Use an absolute Linux path (e.g. /opt/projects) or start with ~." "$p"; return 0 ;;
      *) printf "'%s' must be an absolute path (starting with /) or start with ~ (your home folder)." "$p"; return 0 ;;
    esac
  done
}

is_interactive() { [ "${DEVENV_FORCE_INTERACTIVE:-}" = "1" ] || [ -t 0 ]; }

java_versions_norm() {
  # $1 = a JAVA__VERSIONS value ("8, 11,17"). Prints it normalized (sorted
  # ascending, de-duplicated, comma-separated, no spaces); prints nothing when
  # empty or when any entry is not a positive integer.
  local rest part out=""
  case "$1" in *[![:space:]]*) ;; *) return 0 ;; esac
  rest="$1,"
  while [ -n "$rest" ]; do
    part="${rest%%,*}"; rest="${rest#*,}"
    part="${part#"${part%%[![:space:]]*}"}"; part="${part%"${part##*[![:space:]]}"}"
    case "$part" in ''|0*|*[!0-9]*) return 0 ;; esac
    [ "${#part}" -le 4 ] || return 0
    out="$out$part"$'\n'
  done
  printf '%s' "$out" | sort -nu | paste -sd, -
}

java_default_in_list() {
  # $1 = default value, $2 = normalized list. Succeeds when $1 is a positive
  # integer present in the list.
  case "$1" in ''|0*|*[!0-9]*) return 1 ;; esac
  case ",$2," in *",$1,"*) return 0 ;; *) return 1 ;; esac
}

current_java_versions() {
  # The list JAVA__DEFAULT must belong to: a fresh answer if there is one,
  # else the file's value when valid, else the sample's. Normalized.
  local v=""
  if [ -n "${VAL_JAVA__VERSIONS:-}" ]; then v="$(java_versions_norm "$VAL_JAVA__VERSIONS")"; fi
  if [ -z "$v" ] && [ -f "$CONFIG_FILE" ]; then v="$(java_versions_norm "$(get_config_value JAVA__VERSIONS)")"; fi
  if [ -z "$v" ]; then v="$(java_versions_norm "$(get_config_value JAVA__VERSIONS "$SAMPLE_FILE")")"; fi
  printf '%s' "$v"
}

get_config_value() {
  # $1 = full key, $2 = file (default: CONFIG_FILE). Prints the trimmed value
  # of the first matching KEY=value line (empty if missing or empty). The
  # `|| true` keeps `set -e`/pipefail from aborting on grep's no-match.
  local key="$1" file="${2:-$CONFIG_FILE}"
  # A UTF-8 BOM (Windows editors) on line 1 is stripped so a first-line key still matches.
  { sed "1s/^$(printf '\357\273\277')//" "$file" | grep -E "^[[:space:]]*${key}[[:space:]]*=" || true; } \
    | head -n1 | cut -d= -f2- | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/\r$//'
}

path_shape_error() {
  # $1 = value. Prints an error message when it is not a valid Linux path
  # shape (relative fragment or /absolute); prints nothing when fine. The
  # '\' below is quoted deliberately - an unquoted \ in a case pattern
  # matches two literal backslashes, not one.
  case "$1" in
    [A-Za-z]:'\'*|[A-Za-z]:/*|'\\'*|[A-Za-z]:*)
      printf "'%s' looks like a Windows path. Use a Linux path (e.g. /opt/tools/...) or a path relative to your home folder." "$1" ;;
  esac
}

resolve_configured_path() {
  # $1 = full key name (for error messages), $2 = raw value
  local key="$1" value="$2" msg
  msg="$(path_shape_error "$value")"
  if [ -n "$msg" ]; then
    log "ERROR" "$key is invalid: $msg"
    exit 1
  fi
  case "$value" in
    /*) printf '%s' "$value" ;;
    *) printf '%s/%s' "$HOME" "$value" ;;
  esac
}

check_writable() {
  # $1 = dir. Creates it (no sudo) and proves it is writable; on failure
  # prints the error text and returns 1.
  local dir="$1" out probe
  if ! out="$(mkdir -p "$dir" 2>&1)"; then printf '%s' "$out"; return 1; fi
  probe="$dir/.devenv-write-test-$$"
  if ! out="$( { : > "$probe"; } 2>&1 )"; then printf '%s' "$out"; return 1; fi
  rm -f "$probe"
}

ask() {
  # $1 = prompt, $2 = default. Result in ANSWER (global: stdout is reserved).
  local line
  if [ -n "$2" ]; then printf '%s [%s]: ' "$1" "$2" >&2; else printf '%s: ' "$1" >&2; fi
  if ! IFS= read -r line && [ -z "$line" ]; then
    printf '\n' >&2
    log "ERROR" "Input closed before the configuration questions were answered"
    exit 1
  fi
  line="${line%$'\r'}"
  line="${line#"${line%%[![:space:]]*}"}"
  line="${line%"${line##*[![:space:]]}"}"
  ANSWER="${line:-$2}"
}

ask_setting() {
  # $1 = key, $2 = default. Loops until the answer is non-empty and valid.
  local key="$1" default="$2" msg resolved err
  while :; do
    case "$key" in
      JAVA__LOCAL_PATHS|MAVEN__LOCAL_PATH)
        # Optional: Enter = the shown default (empty when none), "-" clears it.
        ask "$key (optional: existing home(s)$([ "$key" = JAVA__LOCAL_PATHS ] && printf ', separated by semicolons'); Enter = none/keep, - clears)" "$default"
        [ "$ANSWER" = "-" ] && ANSWER=""
        msg="$(local_paths_error "$key" "$ANSWER")"
        if [ -n "$msg" ]; then log "WARN" "$key: $msg"; continue; fi
        return 0 ;;
      CORPORATE__RESTRICTED)
        # Optional: Enter = the shown default (empty when none), "-" clears it.
        ask "CORPORATE__RESTRICTED (optional: true = corporate machine with antivirus/EDR or restricted permissions, WezTerm is not installed and is removed; false or empty = no; Enter = keep, - clears)" "$default"
        ANSWER="$(printf '%s' "$ANSWER" | tr '[:upper:]' '[:lower:]')"
        [ "$ANSWER" = "-" ] && ANSWER=""
        case "$ANSWER" in
          ''|true|false) return 0 ;;
          *) log "WARN" "CORPORATE__RESTRICTED '$ANSWER' must be true, false or empty."; continue ;;
        esac ;;
      FOLDER__SHORTCUTS)
        # Optional: Enter = the shown default (empty when none), "-" clears it.
        ask "FOLDER__SHORTCUTS (optional: up to 9 folders for yazi's g 1..g 9 and nav's t, separated by semicolons; absolute or ~; Enter = none/keep, - clears)" "$default"
        [ "$ANSWER" = "-" ] && ANSWER=""
        msg="$(shortcuts_error "$ANSWER")"
        if [ -n "$msg" ]; then log "WARN" "$key: $msg"; continue; fi
        return 0 ;;
      GIT__NAME)  ask "GIT__NAME (your git user.name)" "$default" ;;
      GIT__EMAIL) ask "GIT__EMAIL (your git user.email)" "$default" ;;
      GIT__SSL_VERIFY) ask "GIT__SSL_VERIFY (verify git HTTPS certificates: true or false)" "$default" ;;
      JAVA__VERSIONS) ask "JAVA__VERSIONS (comma-separated Temurin majors)" "$default" ;;
      JAVA__DEFAULT)  ask "JAVA__DEFAULT (system default, one of the versions)" "$default" ;;
      *)          ask "$key" "$default" ;;
    esac
    if [ -z "$ANSWER" ]; then log "WARN" "$key is required and cannot be empty."; continue; fi
    case "$key" in
      GIT__NAME) return 0 ;;
      GIT__SSL_VERIFY)
        ANSWER="$(printf '%s' "$ANSWER" | tr '[:upper:]' '[:lower:]')"
        case "$ANSWER" in
          true) return 0 ;;
          false)
            log "WARN" "GIT__SSL_VERIFY=false turns OFF certificate verification for EVERY git HTTPS remote: credentials and code become exposed to man-in-the-middle attacks. Prefer the system certificate store, http.sslCAInfo or a per-host override (see git/README.md)."
            return 0 ;;
          *) log "WARN" "GIT__SSL_VERIFY '$ANSWER' must be true or false."; continue ;;
        esac ;;
      JAVA__VERSIONS)
        msg="$(java_versions_norm "$ANSWER")"
        if [ -z "$msg" ]; then log "WARN" "JAVA__VERSIONS '$ANSWER' must be a comma-separated list of positive integers (e.g. 8,11,17,21,25)."; continue; fi
        ANSWER="$msg"
        return 0 ;;
      JAVA__DEFAULT)
        msg="$(current_java_versions)"
        case "$ANSWER" in ''|0*|*[!0-9]*) log "WARN" "JAVA__DEFAULT '$ANSWER' must be a positive integer."; continue ;; esac
        if ! java_default_in_list "$ANSWER" "$msg"; then log "WARN" "JAVA__DEFAULT $ANSWER is not in JAVA__VERSIONS ($msg)."; continue; fi
        return 0 ;;
      GIT__EMAIL)
        case "$ANSWER" in
          *@*) return 0 ;;
          *) log "WARN" "GIT__EMAIL '$ANSWER' must contain '@'."; continue ;;
        esac ;;
    esac
    msg="$(path_shape_error "$ANSWER")"
    if [ -n "$msg" ]; then log "WARN" "$key: $msg"; continue; fi
    resolved="$(resolve_configured_path "$key" "$ANSWER")"
    if ! err="$(check_writable "$resolved")"; then
      log "WARN" "$key: cannot create/write '$resolved': $err"
      continue
    fi
    log "$key -> $resolved"
    return 0
  done
}

write_config() {
  # Builds the WHOLE file from the known keys: a short header, only THIS OS's
  # block and the GIT block - so the result is always exactly one OS block.
  # Never edited in place: other-OS/unknown keys and old comments are dropped.
  # A value comes from VAL_<key> (a fresh answer) when set, else from the
  # current file, else from the sample. Values are read BEFORE the file is
  # overwritten.
  local key var tmp
  for key in $ALL_KEYS; do
    var="VAL_$key"
    if [ -n "${!var+x}" ]; then printf -v "CUR_$key" '%s' "${!var}"
    elif [ -f "$CONFIG_FILE" ]; then printf -v "CUR_$key" '%s' "$(get_config_value "$key")"
    else printf -v "CUR_$key" '%s' "$(get_config_value "$key" "$SAMPLE_FILE")"
    fi
  done
  tmp="$(mktemp)"
  {
    printf '%s\n' \
      "# Per-machine configuration, generated by prereq.sh (Linux). Gitignored." \
      "# Edit the values by hand, or re-run prereq.sh to be asked again." \
      "# Format: KEY=value, no quoting. Paths are relative to your home folder or" \
      "# absolute for this OS. Every value is required. Full documentation of every" \
      "# key: application.properties.sample." \
      "" \
      "# Where downloaded archives are kept." \
      "LINUX__DOWNLOADS_DIR=$CUR_LINUX__DOWNLOADS_DIR" \
      "# Where portable tools are extracted (one subfolder per tool)." \
      "LINUX__INSTALL_DIR=$CUR_LINUX__INSTALL_DIR" \
      "# Where config files are moved before this repo overwrites them." \
      "LINUX__BACKUP_DIR=$CUR_LINUX__BACKUP_DIR" \
      "" \
      "# Git identity, written to ~/.gitconfig.local by git/install.ps1." \
      "GIT__NAME=$CUR_GIT__NAME" \
      "GIT__EMAIL=$CUR_GIT__EMAIL" \
      "# true|false. false turns OFF TLS certificate verification for every git" \
      "# HTTPS remote (http.sslVerify=false in ~/.gitconfig.local): man-in-the-middle risk." \
      "GIT__SSL_VERIFY=$(printf '%s' "$CUR_GIT__SSL_VERIFY" | tr '[:upper:]' '[:lower:]')" \
      "" \
      "# JDKs java/install.ps1 installs (Temurin majors, comma-separated) and the" \
      "# one that is the system default (must be in the list). Same on every OS." \
      "JAVA__VERSIONS=$CUR_JAVA__VERSIONS" \
      "JAVA__DEFAULT=$CUR_JAVA__DEFAULT" \
      "# OPTIONAL (may be empty = download): existing JDK homes, separated by ;" \
      "# Each major must be in JAVA__VERSIONS. Example: /opt/jdk-21.0.2" \
      "JAVA__LOCAL_PATHS=$CUR_JAVA__LOCAL_PATHS" \
      "" \
      "# OPTIONAL (may be empty = download): an existing Maven home." \
      "MAVEN__LOCAL_PATH=$CUR_MAVEN__LOCAL_PATH" \
      "" \
      "# OPTIONAL (may be empty = none): up to 9 folders for yazi's g 1 .. g 9 and nav's t," \
      "# separated by ; - each absolute or starting with ~ (home). Example: ~/projects;/opt/work" \
      "FOLDER__SHORTCUTS=$CUR_FOLDER__SHORTCUTS" \
      "" \
      "# OPTIONAL (may be empty = false): true on a corporate machine (antivirus/EDR," \
      "# restricted permissions) - WezTerm is then not installed, and removed if present." \
      "CORPORATE__RESTRICTED=$(printf '%s' "$CUR_CORPORATE__RESTRICTED" | tr '[:upper:]' '[:lower:]')"
  } > "$tmp"
  cat "$tmp" > "$CONFIG_FILE"
  rm -f "$tmp"
  for key in $ALL_KEYS; do unset "VAL_$key"; done
}

extra_keys() {
  # $1 = file. Prints the keys outside this OS's block and GIT__* (the other
  # OS's block or unknown ones), space separated.
  local key out=""
  while IFS= read -r key; do
    case " $ALL_KEYS " in *" $key "*) ;; *) out="$out $key" ;; esac
  done < <(sed "1s/^$(printf '\357\273\277')//" "$1" | { grep -oE '^[[:space:]]*[A-Za-z0-9_]+[[:space:]]*=' || true; } | tr -d ' \t\r=' | sort -u)
  printf '%s' "${out# }"
}

default_for() {
  # $1 = key. Current file value if valid, else the sample's (paths) or
  # `git config --global` (git identity).
  local key="$1" value=""
  [ -f "$CONFIG_FILE" ] && value="$(get_config_value "$key")"
  case "$key" in
    JAVA__LOCAL_PATHS|MAVEN__LOCAL_PATH|FOLDER__SHORTCUTS|CORPORATE__RESTRICTED) ;;   # optional: the file's value, else empty
    GIT__NAME)  [ -z "$value" ] && command -v git >/dev/null 2>&1 && value="$(git config --global user.name 2>/dev/null || true)" ;;
    GIT__EMAIL) [ -z "$value" ] && command -v git >/dev/null 2>&1 && value="$(git config --global user.email 2>/dev/null || true)" ;;
    GIT__SSL_VERIFY)
      value="$(printf '%s' "$value" | tr '[:upper:]' '[:lower:]')"
      case "$value" in true|false) ;; *) value="true" ;; esac ;;
    JAVA__VERSIONS) value="$(current_java_versions)" ;;
    JAVA__DEFAULT)
      local list sample_default
      list="$(current_java_versions)"
      if ! java_default_in_list "$value" "$list"; then
        sample_default="$(get_config_value JAVA__DEFAULT "$SAMPLE_FILE")"
        if java_default_in_list "$sample_default" "$list"; then value="$sample_default"; else value="${list##*,}"; fi
      fi ;;
    *)
      if [ -n "$value" ] && [ -n "$(path_shape_error "$value")" ]; then value=""; fi
      [ -z "$value" ] && value="$(get_config_value "$key" "$SAMPLE_FILE")" ;;
  esac
  printf '%s' "$value"
}

invalid_keys() {
  # Prints the required keys that are missing/empty/invalid in CONFIG_FILE.
  # $1 = "ask-absent" (interactive): an OPTIONAL key missing from the file is
  # listed too, so it is asked once. Optional keys may be empty; a non-empty
  # one must pass local_paths_error.
  local key value out="" present
  for key in $OPTIONAL_KEYS; do
    value="$(get_config_value "$key")"
    present=0
    grep -qE "^[[:space:]]*${key}[[:space:]]*=" "$CONFIG_FILE" && present=1
    if [ "$present" = 0 ]; then [ "${1:-}" = "ask-absent" ] && out="$out $key"; continue; fi
    if [ "$key" = "FOLDER__SHORTCUTS" ]; then
      [ -n "$(shortcuts_error "$value")" ] && out="$out $key"
      continue
    fi
    if [ "$key" = "CORPORATE__RESTRICTED" ]; then
      case "$(printf '%s' "$value" | tr '[:upper:]' '[:lower:]')" in ''|true|false) ;; *) out="$out $key" ;; esac
      continue
    fi
    [ -n "$(local_paths_error "$key" "$value")" ] && out="$out $key"
  done
  for key in $REQUIRED_KEYS; do
    value="$(get_config_value "$key")"
    if [ -z "$value" ]; then out="$out $key"; continue; fi
    case "$key" in
      GIT__NAME) ;;
      GIT__EMAIL) case "$value" in *@*) ;; *) out="$out $key" ;; esac ;;
      GIT__SSL_VERIFY) case "$(printf '%s' "$value" | tr '[:upper:]' '[:lower:]')" in true|false) ;; *) out="$out $key" ;; esac ;;
      JAVA__VERSIONS) [ -n "$(java_versions_norm "$value")" ] || out="$out $key" ;;
      JAVA__DEFAULT) java_default_in_list "$value" "$(java_versions_norm "$(get_config_value JAVA__VERSIONS)")" || out="$out $key" ;;
      *) [ -n "$(path_shape_error "$value")" ] && out="$out $key" ;;
    esac
  done
  printf '%s' "${out# }"
}

ask_and_store() {
  # $@ = keys to ask. Answers are collected first, then the file is rebuilt.
  local key
  for key in "$@"; do
    ask_setting "$key" "$(default_for "$key")"
    printf -v "VAL_$key" '%s' "$ANSWER"
  done
  write_config
}

INTERACTIVE=0
is_interactive && INTERACTIVE=1

if [ ! -f "$CONFIG_FILE" ]; then
  # application.properties is per machine and gitignored; it is generated
  # here (only this OS's block + GIT__* + JAVA__*), never copied from the sample.
  if [ ! -f "$SAMPLE_FILE" ]; then
    log "ERROR" "Missing config file $CONFIG_FILE and its template $SAMPLE_FILE"
    exit 1
  fi
  if [ "$INTERACTIVE" = 1 ]; then
    log "No application.properties yet - answer the questions below (Enter keeps the [default]; every value is required)."
    # shellcheck disable=SC2086
    ask_and_store $ALL_KEYS
    log "Created $CONFIG_FILE (only the LINUX__, GIT__, JAVA__, MAVEN__, FOLDER__ and CORPORATE__ blocks) with your answers."
  else
    # Sample defaults for this OS's paths; git identity stays empty (the
    # check below then fails by design - it can only be filled in by hand).
    write_config
    log "Non-interactive session: created $CONFIG_FILE with the sample's default values (only the LINUX__, GIT__, JAVA__, MAVEN__, FOLDER__ and CORPORATE__ blocks)."
  fi
fi

if [ "$INTERACTIVE" = 1 ]; then
  EXTRA_WARNED=0
  while :; do
    MISSING="$(invalid_keys ask-absent)"
    EXTRA="$(extra_keys "$CONFIG_FILE")"
    if [ -n "$EXTRA" ] && [ "$EXTRA_WARNED" = 0 ]; then
      log "WARN" "$CONFIG_FILE has key(s) outside the LINUX__, GIT__, JAVA__, MAVEN__, FOLDER__ and CORPORATE__ blocks (other OS or unknown): ${EXTRA// /, }. They will be REMOVED when the file is saved below."
      EXTRA_WARNED=1
    fi
    if [ -n "$MISSING" ]; then
      log "WARN" "$CONFIG_FILE has missing/empty/invalid required value(s): ${MISSING// /, } - asking for them now."
      # shellcheck disable=SC2086
      ask_and_store $MISSING
      log "Saved $CONFIG_FILE."
      continue
    fi
    log "Current settings from $CONFIG_FILE:"
    for key in $PATH_KEYS; do
      printf '  %-24s %s\n' "$key" "$(resolve_configured_path "$key" "$(get_config_value "$key")")" >&2
    done
    printf '  %-24s %s\n' GIT__NAME "$(get_config_value GIT__NAME)" >&2
    printf '  %-24s %s\n' GIT__EMAIL "$(get_config_value GIT__EMAIL)" >&2
    printf '  %-24s %s\n' GIT__SSL_VERIFY "$(get_config_value GIT__SSL_VERIFY)" >&2
    printf '  %-24s %s\n' JAVA__VERSIONS "$(get_config_value JAVA__VERSIONS)" >&2
    printf '  %-24s %s\n' JAVA__DEFAULT "$(get_config_value JAVA__DEFAULT)" >&2
    printf '  %-24s %s\n' JAVA__LOCAL_PATHS "$(get_config_value JAVA__LOCAL_PATHS)" >&2
    printf '  %-24s %s\n' MAVEN__LOCAL_PATH "$(get_config_value MAVEN__LOCAL_PATH)" >&2
    printf '  %-24s %s\n' FOLDER__SHORTCUTS "$(get_config_value FOLDER__SHORTCUTS)" >&2
    printf '  %-24s %s\n' CORPORATE__RESTRICTED "$(get_config_value CORPORATE__RESTRICTED)" >&2
    CHOICE=""
    while [ -z "$CHOICE" ]; do
      ask "Use these settings? [Y/n/e]" "y"
      case "$(printf '%s' "$ANSWER" | tr '[:upper:]' '[:lower:]')" in
        y|yes) CHOICE="y" ;;
        n|no) CHOICE="n" ;;
        e|edit) CHOICE="e" ;;
        *) log "WARN" "Please answer Y, n or e." ;;
      esac
    done
    if [ "$CHOICE" = "y" ]; then
      # Confirmed: a file with extra keys is normalized to the single-OS layout.
      if [ -n "$EXTRA" ]; then
        write_config
        log "Saved $CONFIG_FILE without: ${EXTRA// /, }"
      fi
      break
    fi
    if [ "$CHOICE" = "n" ]; then
      log "WARN" "Aborted by user: nothing was installed and $CONFIG_FILE was left untouched. Edit it and re-run prereq.sh."
      exit 1
    fi
    # shellcheck disable=SC2086
    ask_and_store $ALL_KEYS
    log "Saved $CONFIG_FILE."
  done
else
  EXTRA="$(extra_keys "$CONFIG_FILE")"
  if [ -n "$EXTRA" ]; then
    log "WARN" "$CONFIG_FILE has key(s) outside the LINUX__, GIT__, JAVA__, MAVEN__, FOLDER__ and CORPORATE__ blocks (other OS or unknown): ${EXTRA// /, }. Left untouched (non-interactive); an interactive prereq run removes them."
  fi
  MISSING="$(invalid_keys)"
  if [ -n "$MISSING" ]; then
    log "ERROR" "Non-interactive session and $CONFIG_FILE has missing/empty/invalid required value(s): ${MISSING// /, }. Fill them in (see application.properties.sample) or run prereq.sh from an interactive terminal."
    exit 1
  fi
  log "Non-interactive session: using the existing $CONFIG_FILE as is, no questions asked."
fi

# Resolve AFTER the prompts, so everything below (pwsh7 download/install)
# uses the confirmed values.
DOWNLOADS_DIR="$(resolve_configured_path LINUX__DOWNLOADS_DIR "$(get_config_value LINUX__DOWNLOADS_DIR)")"
INSTALL_DIR="$(resolve_configured_path LINUX__INSTALL_DIR "$(get_config_value LINUX__INSTALL_DIR)")"
BACKUP_DIR="$(resolve_configured_path LINUX__BACKUP_DIR "$(get_config_value LINUX__BACKUP_DIR)")"
mkdir -p "$DOWNLOADS_DIR" "$INSTALL_DIR"
log "DownloadsDir: $DOWNLOADS_DIR"
log "InstallDir:   $INSTALL_DIR"
log "BackupDir:    $BACKUP_DIR"

DEST_DIR="$INSTALL_DIR/pwsh7"
PWSH_BIN="$DEST_DIR/pwsh"

# --- Step 1: is pwsh7 already available anywhere on PATH? -----------------
if command -v pwsh >/dev/null 2>&1; then
  PWSH_BIN="$(command -v pwsh)"
  log "pwsh already on PATH at $PWSH_BIN - skipping download"
elif [ -x "$PWSH_BIN" ]; then
  log "pwsh7 already installed at $PWSH_BIN - skipping download"
else
  log "pwsh7 not found - downloading PowerShell 7 (portable tarball, no sudo)"

  # --- Step 2: resolve the latest release asset URL -----------------------
  REPO="PowerShell/PowerShell"
  PATTERN='powershell-[0-9.]+-linux-x64\.tar\.gz$'
  log "Querying GitHub API for latest release of $REPO"
  URL="$(curl -fsSL --max-time 30 -H "User-Agent: dotfiles-bootstrap" \
      "https://api.github.com/repos/$REPO/releases/latest" \
    | grep -o '"browser_download_url": *"[^"]*"' \
    | sed -E 's/.*"(https[^"]+)"/\1/' \
    | grep -E "$PATTERN" \
    | head -n1)"

  if [ -z "$URL" ]; then
    log "ERROR" "Could not find a linux-x64 tar.gz asset in the latest release of $REPO (offline? GitHub API rate-limited?)"
    exit 1
  fi
  log "Resolved download URL: $URL"

  # --- Step 3: download the tarball into DOWNLOADS_DIR (guarded with a
  # timeout, kept afterwards - not deleted - so a re-run skips the download) -
  TAR_FILE_NAME="$(basename "$URL")"
  TAR_PATH="$DOWNLOADS_DIR/$TAR_FILE_NAME"
  if [ -f "$TAR_PATH" ]; then
    log "Already downloaded at $TAR_PATH - skipping download"
  else
    log "Downloading to $TAR_PATH (timeout 300s)"
    curl -fsSL --max-time 300 "$URL" -o "$TAR_PATH"
  fi
  log "$(du -h "$TAR_PATH" | cut -f1) - extracting to $DEST_DIR"

  # --- Step 4: extract ------------------------------------------------------
  mkdir -p "$DEST_DIR"
  tar -xzf "$TAR_PATH" -C "$DEST_DIR"
  chmod +x "$PWSH_BIN"

  if [ ! -x "$PWSH_BIN" ]; then
    log "ERROR" "pwsh binary not found at $PWSH_BIN after extracting - archive layout may have changed"
    exit 1
  fi
  log "pwsh7 extracted successfully to $PWSH_BIN"
fi

# --- Step 5: put pwsh7 on PATH (current session + persisted) --------------
log "Adding $DEST_DIR to PATH"
case ":$PATH:" in
  *":$DEST_DIR:"*) ;;
  *) export PATH="$PATH:$DEST_DIR" ;;
esac
for rc in "$HOME/.profile" "$HOME/.bashrc"; do
  [ -f "$rc" ] || touch "$rc"
  grep -qF "PATH=\"\$PATH:$DEST_DIR\"" "$rc" 2>/dev/null || printf '\nexport PATH="$PATH:%s"\n' "$DEST_DIR" >> "$rc"
done

log "pwsh7 executable: $PWSH_BIN"
if ! PWSH_VERSION="$("$PWSH_BIN" -NoProfile -Command '$PSVersionTable.PSVersion.ToString()' 2>&1)"; then
  log "ERROR" "pwsh7 downloaded but failed to run. Output was: $PWSH_VERSION"
  cat >&2 <<EOF

This is usually a missing shared library on minimal distros (commonly
libicu). Try: sudo apt-get install -y libicu-dev  (or the libicuXX package
matching your distro), then re-run this script.
EOF
  exit 1
fi
log "pwsh7 version: $PWSH_VERSION"

# --- Step 6: next step (no hand-off: PATH changes only reach NEW terminals) -
log "Done. Open a NEW terminal, cd to $REPO_ROOT and run:"
log "  pwsh ./main.ps1         (interactive menu: pick the tools to install)"
log "  pwsh ./main.ps1 -All    (install everything, non-interactive)"
log "  pwsh ./main.ps1 -List   (list the available tools)"
