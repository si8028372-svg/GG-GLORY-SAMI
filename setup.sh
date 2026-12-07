
#!/data/data/com.termux/files/usr/bin/bash

# ==========================================================
#       SAMI RANK GLORY - FULL TERMUX AUTO SETUP
#       Python | Git | Modules | Auto Detect | Auto Run
# ==========================================================

set -Eeuo pipefail

# ---------------- CONFIG ----------------

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG="$DIR/setup.log"

mkdir -p "$DIR"
touch "$LOG"

exec 3>&1

export DEBIAN_FRONTEND=noninteractive
export PIP_DISABLE_PIP_VERSION_CHECK=1

R='\033[0m'
B='\033[1m'

c() {
    printf '\033[38;5;%sm' "$1"
}

# ---------------- TERMINAL ----------------

tput civis 2>/dev/null || true

cleanup() {
    tput cnorm 2>/dev/null || true
    printf '\033[0m\n'
}

trap cleanup EXIT

trap 'echo; echo -e "$(c 196)${B}✖ Cancelled${R}"; exit 130' INT

# ---------------- HELPERS ----------------

info() {
    echo -e "  $(c 51)${B}➜${R} $(c 159)$1${R}"
}

ok() {
    echo -e "  $(c 46)${B}✔ $1${R}"
}

warn() {
    echo -e "  $(c 226)⚠ $1${R}"
}

fail() {
    echo -e "\n  $(c 196)${B}✖ $1${R}"
    echo -e "  $(c 245)Log: $LOG${R}\n"
    exit 1
}

step() {
    echo
    echo -e "$(c 51)${B}▶ $1${R}"
    echo -e "$(c 245)────────────────────────────────────────────${R}"
}

# ---------------- LOG ----------------

log_run() {
    "$@" >> "$LOG" 2>&1
}

# ---------------- SPINNER ----------------

run_task() {

    local msg="$1"
    shift

    local frames=(⚡ ⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇)
    local colors=(196 202 208 214 220 226 118 46 51)
    local i=0
    local rc=0

    "$@" >> "$LOG" 2>&1 &
    local pid=$!

    while kill -0 "$pid" 2>/dev/null; do

        printf '\r  %b%s%b %b%s%b\033[K' \
            "$(c "${colors[$((i % ${#colors[@]}))]}")${B}" \
            "${frames[$((i % ${#frames[@]}))]}" \
            "$R" \
            "$(c 51)" "$msg" "$R"

        i=$((i+1))
        sleep 0.12

    done

    if wait "$pid"; then
        rc=0
    else
        rc=$?
    fi

    if [ "$rc" -eq 0 ]; then
        printf '\r  %b✔ SUCCESS%b %b%s%b\033[K\n' \
            "$(c 46)${B}" "$R" "$(c 118)" "$msg" "$R"
    else
        printf '\r  %b✖ FAILED%b %b%s%b\033[K\n' \
            "$(c 196)${B}" "$R" "$(c 203)" "$msg" "$R"
    fi

    return "$rc"
}

# ---------------- LOGO ----------------

logo() {

    clear 2>/dev/null || true

    echo
    echo -e "$(c 196)${B}  ███████╗ █████╗ ███╗   ███╗██╗${R}"
    echo -e "$(c 202)${B}  ██╔════╝██╔══██╗████╗ ████║██║${R}"
    echo -e "$(c 208)${B}  ███████╗███████║██╔████╔██║██║${R}"
    echo -e "$(c 226)${B}  ╚════██║██╔══██║██║╚██╔╝██║██║${R}"
    echo -e "$(c 46)${B}  ███████║██║  ██║██║ ╚═╝ ██║██║${R}"
    echo -e "$(c 51)${B}  ╚══════╝╚═╝  ╚═╝╚═╝     ╚═╝╚═╝${R}"

    echo
    echo -e "$(c 51)${B}  ⚡ SAMI RANK GLORY ⚡${R}"
    echo -e "$(c 245)  TERMUX AUTO SETUP & RUNNER V3.0${R}"
    echo
}

# ---------------- START ----------------

: > "$LOG"

logo

# ==========================================================
# 0. DIRECTORY
# ==========================================================

step "[0/6] Workspace"

info "Script directory: $DIR"

cd "$DIR" || fail "Cannot enter script directory"

ok "Workspace ready"

# ==========================================================
# 1. STORAGE
# ==========================================================

step "[1/6] Storage Permission"

if [ -d "$HOME/storage" ]; then

    ok "Storage permission already configured"

else

    if command -v termux-setup-storage >/dev/null 2>&1; then

        info "Requesting storage permission..."

        termux-setup-storage || true

        sleep 2

        if [ -d "$HOME/storage" ]; then
            ok "Storage configured"
        else
            warn "Storage permission not confirmed"
        fi

    else

        warn "Storage command unavailable"

    fi

fi

# ==========================================================
# 2. PYTHON AND GIT
# ==========================================================

step "[2/6] Python Environment"

command -v pkg >/dev/null 2>&1 || fail "Termux pkg unavailable"

if ! command -v python >/dev/null 2>&1; then

    run_task "Installing Python..." \
        pkg install -y python \
        || fail "Python installation failed"

else

    ok "Python: $(python --version 2>&1)"

fi

if ! command -v git >/dev/null 2>&1; then

    run_task "Installing Git..." \
        pkg install -y git \
        || fail "Git installation failed"

else

    ok "Git already installed"

fi

# Never upgrade pip in Termux.

if python -m pip --version >> "$LOG" 2>&1; then
    ok "Termux pip available"
else
    run_task "Installing Termux pip..." \
        pkg install -y python-pip \
        || fail "pip installation failed"
fi

# ==========================================================
# 3. MODULES
# ==========================================================

step "[3/6] Python Modules"

MODULES=(
    "httpx:httpx"
    "aiohttp:aiohttp"
    "requests:requests"
    "pycryptodome:Crypto"
    "protobuf:google.protobuf"
    "protobuf-decoder:protobuf_decoder"
    "google-play-scraper:google_play_scraper"
    "colorama:colorama"
    "flask:flask"
)

for item in "${MODULES[@]}"; do

    pkg_name="${item%%:*}"
    import_name="${item##*:}"

    if python -c "import $import_name" >> "$LOG" 2>&1; then

        ok "$pkg_name already installed"

    else

        run_task "Installing $pkg_name..." \
            python -m pip install --no-cache-dir "$pkg_name" \
            || warn "$pkg_name installation failed"

        if python -c "import $import_name" >> "$LOG" 2>&1; then
            ok "$pkg_name verified"
        else
            warn "$pkg_name import verification failed"
        fi

    fi

done

# ==========================================================
# 4. APPLICATION DIRECTORY DETECTION
# ==========================================================

step "[4/6] Application Detection"

SEARCH_DIRS=(
    "$DIR"
    "$DIR/GG-GLORY-SAMI"
    "$DIR/GLORY-BOT"
    "$HOME/GG-GLORY-SAMI"
    "$HOME/glory/GLORY-BOT"
)

APP_DIR=""
RUN_FILE=""

for folder in "${SEARCH_DIRS[@]}"; do

    [ -d "$folder" ] || continue

    if [ -f "$folder/main.py" ]; then

        APP_DIR="$folder"
        RUN_FILE="main.py"
        break

    elif [ -f "$folder/app.py" ]; then

        APP_DIR="$folder"
        RUN_FILE="app.py"
        break

    elif [ -f "$folder/bot.py" ]; then

        APP_DIR="$folder"
        RUN_FILE="bot.py"
        break

    fi

done

if [ -z "$APP_DIR" ]; then

    fail "No main.py, app.py or bot.py found"

fi

cd "$APP_DIR" || fail "Cannot enter application directory"

ok "Application found: $RUN_FILE"

info "Application directory: $APP_DIR"

# ==========================================================
# 5. REQUIREMENTS
# ==========================================================

step "[5/6] Requirements"

if [ -f "$APP_DIR/requirements.txt" ]; then

    info "Installing project requirements..."

    if python -m pip install --no-cache-dir \
        -r "$APP_DIR/requirements.txt" >> "$LOG" 2>&1; then

        ok "Requirements installed"

    else

        fail "Requirements installation failed. Check setup.log"

    fi

else

    warn "requirements.txt not found"

fi

# ==========================================================
# PROTOBUF VERIFICATION
# ==========================================================

info "Checking Protobuf runtime..."

if python -c "from google.protobuf import runtime_version" >> "$LOG" 2>&1; then

    ok "Protobuf runtime compatible"

else

    warn "Protobuf runtime does not expose runtime_version"

    info "Check generated *_pb2.py compatibility"

fi

# ==========================================================
# 6. RUN APPLICATION
# ==========================================================

step "[6/6] Starting Application"

cd "$APP_DIR" || fail "Application directory unavailable"

[ -f "$RUN_FILE" ] || fail "$RUN_FILE not found"

echo
echo -e "$(c 51)${B}════════════════════════════════════════════${R}"
echo -e "$(c 46)${B}          ⚡ STARTING SAMI GLORY ⚡          ${R}"
echo -e "$(c 51)${B}════════════════════════════════════════════${R}"
echo

info "Python: $(python --version)"
info "Application: $RUN_FILE"
info "Directory: $APP_DIR"
info "Log: $LOG"

echo

tput cnorm 2>/dev/null || true

# Preserve application output and log it.
set +e
python -u "$RUN_FILE" 2>&1 | tee -a "$LOG"
APP_STATUS=${PIPESTATUS[0]}
set -e

echo

if [ "$APP_STATUS" -eq 0 ]; then
    ok "Application finished successfully"
else
    fail "Application exited with code $APP_STATUS"
fi

echo
echo -e "$(c 51)${B}════════════════════════════════════════════${R}"
echo
