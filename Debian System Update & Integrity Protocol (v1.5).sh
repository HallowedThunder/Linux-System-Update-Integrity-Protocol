#!/usr/bin/env bash
# ==============================================================================
# Debian System Update & Integrity Protocol (v1.5)
# ==============================================================================
set -euo pipefail

# Hardened Environment
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
umask 027

LOG_DIR="/var/log/system-update"
LOG_FILE="${LOG_DIR}/update-$(date +%F_%H-%M-%S).log"
WEBHOOK_URL=""
START_TIME=$SECONDS
SPINNER_PID=""

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

stop_spinner() {
    if [[ -n "$SPINNER_PID" ]] && kill -0 "$SPINNER_PID" 2>/dev/null; then
        kill "$SPINNER_PID" >/dev/null 2>&1 || true
        wait "$SPINNER_PID" 2>/dev/null || true
        echo -en "\r\033[K"
    fi
}

cleanup() {
    stop_spinner
}
trap cleanup EXIT

log() {
    local type="$1"
    local message="$2"
    local timestamp
    timestamp=$(date +'%Y-%m-%d %H:%M:%S')
    case "$type" in
        INFO)    echo -e "${BLUE}[INFO]${NC} ${timestamp} - ${message}" | tee -a "$LOG_FILE" ;;
        SUCCESS) echo -e "${GREEN}[ OK ]${NC} ${timestamp} - ${message}" | tee -a "$LOG_FILE" ;;
        WARN)    echo -e "${YELLOW}[WARN]${NC} ${timestamp} - ${message}" | tee -a "$LOG_FILE" ;;
        ERROR)   echo -e "${RED}[FAIL]${NC} ${timestamp} - ${message}" | tee -a "$LOG_FILE" ;;
    esac
}

start_spinner() {
    local message="$1"
    if [ ! -t 1 ]; then
        log INFO "$message"
        return
    fi

    local spin_chars="/-\|"
    (
        while true; do
            for (( i=0; i<${#spin_chars}; i++ )); do
                echo -en "\r${BLUE}[${spin_chars:$i:1}]${NC} $(date +'%Y-%m-%d %H:%M:%S') - ${message}"
                sleep 0.1
            done
        done
    ) &
    SPINNER_PID=$!
}

send_alert() {
    local error_msg="$1"
    stop_spinner
    log ERROR "$error_msg"
    logger -p syslog.err -t SYS_UPDATE "$error_msg"
    
    if [[ -n "$WEBHOOK_URL" ]]; then
        curl -s -X POST -H 'Content-type: application/json' \
        --data "{\"text\":\"🚨 **System Alert:** $error_msg\n**Log:** $LOG_FILE\"}" \
        "$WEBHOOK_URL" > /dev/null || true
    fi

    echo -e "\n${RED}========================================================${NC}"
    echo -e "${RED}             🚨 UPDATE PROTOCOL FAILED 🚨               ${NC}"
    echo -e "${RED}========================================================${NC}"
    echo -e "${YELLOW}Review the exact point of failure here:${NC}"
    echo -e "cat $LOG_FILE\n"
    echo -e "${BLUE}--- Quick Troubleshooting Guide ---${NC}"
    echo -e "1. ${YELLOW}APT Failure:${NC} Run 'sudo apt update' to check repositories"
    echo -e "2. ${YELLOW}Service Failure:${NC} Run 'systemctl --failed' to identify crashed daemon"
    echo -e "3. ${YELLOW}Network Timeout:${NC} Ensure internet connectivity and DNS resolution."
    echo -e "${RED}========================================================${NC}\n"
}

error_handler() {
    local exit_code=$?
    local line_no=$1
    if [[ $exit_code -ne 0 ]]; then
        send_alert "Execution failed unexpectedly on Line $line_no (Code $exit_code)."
    fi
}
trap 'error_handler $LINENO' ERR

check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        echo -e "${RED}Fatal: Root privileges required.${NC}"
        exit 1
    fi
}

check_network() {
    if ! curl -s --head --request GET --connect-timeout 5 https://debian.org >/dev/null; then
        echo -e "${RED}Fatal: Network or DNS unreachable. Cannot proceed with updates.${NC}"
        exit 1
    fi
}

ensure_dependencies() {
    if ! command -v apt &> /dev/null; then
        send_alert "APT package manager missing."
        exit 1
    fi
}

run_cmd() {
    log INFO "Exec: $*"
    "$@" 2>&1 | tee -a "$LOG_FILE"
}

run_silent() {
    local message="$1"
    shift
    echo "[INFO] $(date +'%Y-%m-%d %H:%M:%S') - Exec: $*" >> "$LOG_FILE"
    
    start_spinner "$message"
    
    if "$@" >> "$LOG_FILE" 2>&1; then
        stop_spinner
    else
        stop_spinner
        return 1
    fi
}

format_time() {
    local t=$1
    local m=$((t / 60))
    local s=$((t % 60))
    if [[ $m -gt 0 ]]; then
        echo "${m}m ${s}s"
    else
        echo "${s}s"
    fi
}

main() {
    clear
    echo -e "${BLUE}========================================================${NC}"
    echo -e "${BLUE}        DEBIAN SYSTEM UPDATE & INTEGRITY PROTOCOL       ${NC}"
    echo -e "${BLUE}========================================================${NC}"
    
    check_root
    mkdir -p "$LOG_DIR"

    # Safe Lock Mechanism
    mkdir -p /run/lock
    exec 9> /run/lock/system-update.lock
    if ! flock -n 9; then
        echo -e "${YELLOW}[WARN] Update protocol is already running. Aborting.${NC}"
        exit 1
    fi

    check_network
    ensure_dependencies
    
    log INFO "Initializing update sequence..."

    # 1. Base System Updates (Non-interactive to prevent dialog popups)
    run_cmd apt update
    run_cmd env DEBIAN_FRONTEND=noninteractive apt full-upgrade -y
    log SUCCESS "Base packages current."

    # 2. Ecosystem Updates
    if command -v flatpak &> /dev/null; then
        run_cmd flatpak update --noninteractive || true
        log SUCCESS "Flatpak synchronised."
    fi

    if command -v fwupdmgr &> /dev/null; then
        run_silent "Verifying firmware state against LVFS..." fwupdmgr refresh --force --no-unreported-check || true
        run_silent "Applying hardware updates..." fwupdmgr update -y || true
        log SUCCESS "Firmware state verified."
    fi

    # 3. Maintenance & Cleanup
    run_cmd apt autoremove --purge -y
    run_cmd apt clean
    log SUCCESS "Orphaned packages and APT cache cleared."
    
    if command -v flatpak &> /dev/null; then
        run_silent "Scrubbing unused Flatpak runtimes..." flatpak uninstall --unused --noninteractive || true
        log SUCCESS "Deep Flatpak cleanup complete."
    fi

    log INFO "Pruning logs older than 30 days..."
    find "$LOG_DIR" -type f -name "*.log" -mtime +30 -exec rm -f {} \;
    log SUCCESS "Log rotation complete."

    # 4. Integrity Checks
    echo -e "\n${BLUE}--- Diagnostics ---${NC}"
    
    # dpkg --audit checks for broken or partially installed packages
    if run_silent "Verifying dpkg database structure..." dpkg --audit; then
        log SUCCESS "dpkg database healthy."
    else
        send_alert "dpkg database corruption detected. Run 'apt --fix-broken install'."
    fi

    FAILED_SERVICES=$(systemctl --failed --no-legend)
    if [[ -z "$FAILED_SERVICES" ]]; then
        log SUCCESS "Systemd services normal."
    else
        send_alert "Failed systemd services:\n$FAILED_SERVICES"
    fi

    ROOT_USAGE=$(df --output=pcent / | tail -n 1 | tr -d ' %')
    if [[ "$ROOT_USAGE" -ge 90 ]]; then
        log WARN "Root filesystem critical (${ROOT_USAGE}%)."
    else
        log SUCCESS "Storage threshold normal (${ROOT_USAGE}%)."
    fi

    # 5. Final State
    echo -e "\n${BLUE}--- Final State ---${NC}"
    
    local exec_time
    exec_time=$(format_time $((SECONDS - START_TIME)))

    # Debian flags kernel/core updates by creating this file
    if [[ -f /var/run/reboot-required ]]; then
        log WARN "Kernel/Core-lib updated. Execution time: ${exec_time}."
        echo -e "${YELLOW}>> REBOOT REQUIRED <<${NC}"
    else
        log SUCCESS "Update complete in ${exec_time}. No reboot required."
    fi

    echo -e "${BLUE}========================================================${NC}"
    echo -e "${GREEN}Log committed: $LOG_FILE${NC}"
}

main
