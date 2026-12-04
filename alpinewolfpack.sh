#!/usr/bin/env bash
#
# AlpineWolfPack - Lightweight Pentest / Recon Toolkit
# Developed by DezTheJackal
# For authorized testing and educational purposes only
#
# Originally built for Alpine Linux on iSH (iOS). v2.0 adds Termux (Android)
# support, fixes a printf format-string bug, strips ANSI codes from log
# files, adds input validation, timeouts, parallel scanning, dependency
# auto-detection per platform, and a non-interactive CLI mode.
#
# Usage:
#   ./alpinewolfpack.sh                 interactive menu
#   ./alpinewolfpack.sh <tool> [args]   scriptable / non-interactive mode
#   ./alpinewolfpack.sh --help          full CLI reference
#
# Requires bash (not /bin/sh) for: local -n namerefs, jobs/wait -n job
# control used for parallel scans. Alpine: `apk add bash`. Termux ships
# bash by default.

VERSION="2.0"
TOOLS_DIR="$HOME/alpinewolfpack-tools"
LOG_DIR="$HOME/alpinewolfpack-logs"
UA="AlpineWolfPack/${VERSION} (+https://github.com/DezTheJackal/AlpineWolfPack)"
MAX_PARALLEL="${MAX_PARALLEL:-16}"   # override: MAX_PARALLEL=32 ./alpinewolfpack.sh ...

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

mkdir -p "$TOOLS_DIR" "$LOG_DIR"

trap 'printf "\n"; printf "%b[-] Interrupted.%b\n" "$RED" "$NC"; exit 130' INT

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

timestamp() { date +%Y%m%d_%H%M%S; }

msg_header() { printf "${GREEN}[+] %s${NC}\n" "$1"; }
msg_info()   { printf "${YELLOW}[*] %s${NC}\n" "$1"; }
msg_ok()     { printf "${GREEN}[+] %s${NC}\n" "$1"; }
msg_err()    { printf "${RED}[-] %s${NC}\n" "$1"; }
log_section() { printf '%s\n' "$1" >> "$LOG_FILE"; }

# Detect OS / package manager so install hints and tool choices are correct.
detect_env() {
    if command -v apk >/dev/null 2>&1; then
        PKG_MANAGER="apk"; INSTALL_CMD="apk add"; ENV_NAME="Alpine Linux (iSH)"
    elif [ -n "${PREFIX:-}" ] && [ -d "${PREFIX:-/nonexistent}" ] && command -v pkg >/dev/null 2>&1; then
        PKG_MANAGER="pkg"; INSTALL_CMD="pkg install"; ENV_NAME="Termux (Android)"
    elif command -v apt >/dev/null 2>&1; then
        PKG_MANAGER="apt"; INSTALL_CMD="sudo apt install"; ENV_NAME="Debian/Ubuntu"
    elif command -v pacman >/dev/null 2>&1; then
        PKG_MANAGER="pacman"; INSTALL_CMD="sudo pacman -S"; ENV_NAME="Arch Linux"
    elif command -v dnf >/dev/null 2>&1; then
        PKG_MANAGER="dnf"; INSTALL_CMD="sudo dnf install"; ENV_NAME="Fedora/RHEL"
    else
        PKG_MANAGER="unknown"; INSTALL_CMD="install manually"; ENV_NAME="Unknown platform"
    fi
}

require_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        msg_err "'$1' is required but not installed. Install with: $INSTALL_CMD $1"
        return 1
    fi
    return 0
}

# Reads a non-empty value that doesn't start with '-' (prevents a pasted
# value from being parsed as a flag by nmap/curl/etc - flag injection).
read_target() {
    local __prompt="$1" __val
    while true; do
        printf '%s' "$__prompt"
        read -r __val
        if [ -z "$__val" ]; then
            msg_err "Input cannot be empty."
            continue
        fi
        case "$__val" in
            -*) msg_err "Input cannot start with '-'."; continue ;;
        esac
        break
    done
    REPLY_VAL="$__val"
}

# Use a CLI-supplied argument if present, otherwise prompt interactively.
get_arg_or_prompt() {
    if [ -n "${1:-}" ]; then
        REPLY_VAL="$1"
    else
        read_target "$2"
    fi
}

init_wordlists() {
    local subs="www mail ftp admin blog dev staging api portal vpn autodiscover \
cpanel webmail ns1 ns2 smtp pop imap test shop forum support cdn m mobile git \
gitlab jenkins grafana kibana monitor status help docs owa remote internal intranet"
    local dirs="admin login dashboard api backup temp uploads images css js \
wp-admin wp-content config .git .env phpmyadmin server-status assets static \
media download downloads files docs old private secure cgi-bin"
    [ -f "$TOOLS_DIR/subdomains.txt" ]  || printf '%s\n' $subs > "$TOOLS_DIR/subdomains.txt"
    [ -f "$TOOLS_DIR/directories.txt" ] || printf '%s\n' $dirs > "$TOOLS_DIR/directories.txt"
}

wordlist_or_default() {
    # $1 = user-supplied path (may be empty), $2 = default file in TOOLS_DIR
    if [ -n "${1:-}" ] && [ -r "$1" ]; then
        cat "$1"
    else
        cat "$TOOLS_DIR/$2"
    fi
}

banner() {
    clear
    printf "${BLUE}"
    echo "================================================="
    echo "         AlpineWolfPack v${VERSION}"
    echo "         Developed by DezTheJackal"
    printf "         Platform: %s\n" "$ENV_NAME"
    echo "         For Authorized Testing Only"
    echo "================================================="
    printf "${NC}\n"
}

check_dependencies() {
    msg_header "Dependency Check"
    msg_info "Detected platform: $ENV_NAME (package manager: $PKG_MANAGER)"
    missing=""
    for dep in curl wget nmap whois dig nc python3 openssl; do
        if command -v "$dep" >/dev/null 2>&1; then
            printf "${GREEN}[+] %s found${NC}\n" "$dep"
        else
            printf "${RED}[-] %s not found${NC}\n" "$dep"
            missing="$missing $dep"
        fi
    done
    if command -v ip >/dev/null 2>&1 || command -v ifconfig >/dev/null 2>&1; then
        printf "${GREEN}[+] ip/ifconfig found${NC}\n"
    else
        printf "${RED}[-] neither ip nor ifconfig found${NC}\n"
        missing="$missing iproute2"
    fi
    if command -v traceroute >/dev/null 2>&1 || command -v tracepath >/dev/null 2>&1; then
        printf "${GREEN}[+] traceroute/tracepath found${NC}\n"
    else
        printf "${RED}[-] traceroute/tracepath not found${NC}\n"
        missing="$missing traceroute"
    fi
    if command -v ping >/dev/null 2>&1; then
        printf "${GREEN}[+] ping found${NC}\n"
    else
        printf "${RED}[-] ping not found${NC}\n"
        missing="$missing inetutils"
    fi

    if [ -n "$missing" ]; then
        printf "\n${YELLOW}Install missing packages with:${NC} %s%s\n" "$INSTALL_CMD" "$missing"
        if [ "$PKG_MANAGER" = "pkg" ]; then
            msg_info "Note: on Termux, 'dig' comes from 'dnsutils' and the openssl CLI from 'openssl-tool'."
        fi
    else
        msg_ok "All dependencies satisfied."
    fi
}

# ---------------------------------------------------------------------------
# Tool 1: Port Scanner
# ---------------------------------------------------------------------------
port_scan() {
    msg_header "Port Scanner"
    get_arg_or_prompt "${1:-}" "Enter target IP/hostname: "; target="$REPLY_VAL"
    get_arg_or_prompt "${2:-}" "Enter port range (e.g., 1-1000): "; ports="$REPLY_VAL"
    require_cmd nmap || return 1

    LOG_FILE="$LOG_DIR/portscan_$(timestamp).txt"
    msg_info "Scanning $target ports $ports (TCP connect scan - works without root on iSH/Termux)..."
    nmap -Pn -sT -p "$ports" "$target" | tee "$LOG_FILE"
}

# ---------------------------------------------------------------------------
# Tool 2: Service Version Detection
# ---------------------------------------------------------------------------
service_detect() {
    msg_header "Service Version Detection"
    get_arg_or_prompt "${1:-}" "Enter target IP/hostname: "; target="$REPLY_VAL"
    require_cmd nmap || return 1

    LOG_FILE="$LOG_DIR/services_$(timestamp).txt"
    msg_info "Detecting services on $target..."
    nmap -Pn -sT -sV "$target" | tee "$LOG_FILE"
}

# ---------------------------------------------------------------------------
# Tool 3: DNS Enumeration
# ---------------------------------------------------------------------------
dns_enum() {
    msg_header "DNS Enumeration"
    get_arg_or_prompt "${1:-}" "Enter domain: "; domain="$REPLY_VAL"
    require_cmd dig || return 1

    LOG_FILE="$LOG_DIR/dns_enum_$(timestamp).txt"
    msg_info "Gathering DNS records for $domain..."
    : > "$LOG_FILE"
    for rtype in A AAAA MX NS TXT SOA; do
        echo "=== $rtype Records ===" | tee -a "$LOG_FILE"
        dig "$domain" "$rtype" +short | tee -a "$LOG_FILE"
        echo "" | tee -a "$LOG_FILE"
    done
}

# ---------------------------------------------------------------------------
# Tool 4: WHOIS Lookup
# ---------------------------------------------------------------------------
whois_lookup() {
    msg_header "WHOIS Lookup"
    get_arg_or_prompt "${1:-}" "Enter domain or IP: "; target="$REPLY_VAL"
    require_cmd whois || return 1

    LOG_FILE="$LOG_DIR/whois_$(timestamp).txt"
    msg_info "WHOIS lookup for $target..."
    whois "$target" | tee "$LOG_FILE"
}

# ---------------------------------------------------------------------------
# Tool 5: Subdomain Finder (parallel, wildcard-aware, custom wordlist)
# ---------------------------------------------------------------------------
subdomain_finder() {
    msg_header "Subdomain Finder"
    get_arg_or_prompt "${1:-}" "Enter domain: "; domain="$REPLY_VAL"
    require_cmd dig || return 1

    LOG_FILE="$LOG_DIR/subdomains_$(timestamp).txt"
    : > "$LOG_FILE"

    rand="awp$$chk"
    if [ -n "$(dig +short "$rand.$domain")" ]; then
        msg_err "Warning: $domain resolves wildcard subdomains - results below may be false positives."
    fi

    msg_info "Finding subdomains for $domain (parallel, up to $MAX_PARALLEL at a time)..."
    while read -r sub; do
        [ -z "$sub" ] && continue
        (
            ip=$(dig +short "$sub.$domain" | head -n1)
            if [ -n "$ip" ]; then
                line="Found: $sub.$domain -> $ip"
                printf "${GREEN}[+] %s${NC}\n" "$line"
                printf '%s\n' "$line" >> "$LOG_FILE"
            fi
        ) &
        while [ "$(jobs -rp | wc -l)" -ge "$MAX_PARALLEL" ]; do wait -n 2>/dev/null; done
    done < <(wordlist_or_default "${2:-}" subdomains.txt)
    wait
    msg_ok "Done. Results in $LOG_FILE"
}

# ---------------------------------------------------------------------------
# Tool 6: HTTP Header Analysis
# ---------------------------------------------------------------------------
header_analysis() {
    msg_header "HTTP Header Analysis"
    get_arg_or_prompt "${1:-}" "Enter URL (with http/https): "; url="$REPLY_VAL"
    require_cmd curl || return 1

    LOG_FILE="$LOG_DIR/headers_$(timestamp).txt"
    msg_info "Analyzing headers for $url..."
    curl -s -I -L --max-time 15 -A "$UA" "$url" | tee "$LOG_FILE"
}

# ---------------------------------------------------------------------------
# Tool 7: SSL/TLS Certificate Info
# ---------------------------------------------------------------------------
ssl_info() {
    msg_header "SSL/TLS Certificate Information"
    get_arg_or_prompt "${1:-}" "Enter domain: "; domain="$REPLY_VAL"
    port="${2:-443}"
    require_cmd openssl || return 1

    LOG_FILE="$LOG_DIR/ssl_$(timestamp).txt"
    msg_info "Getting SSL info for $domain:$port..."
    if command -v timeout >/dev/null 2>&1; then
        echo | timeout 10 openssl s_client -connect "$domain:$port" -servername "$domain" 2>/dev/null \
            | openssl x509 -noout -text | tee "$LOG_FILE"
    else
        echo | openssl s_client -connect "$domain:$port" -servername "$domain" 2>/dev/null \
            | openssl x509 -noout -text | tee "$LOG_FILE"
    fi
    [ -s "$LOG_FILE" ] || msg_err "No certificate retrieved - check the host/port and that it speaks TLS."
}

# ---------------------------------------------------------------------------
# Tool 8: Reverse IP (PTR) Lookup
# ---------------------------------------------------------------------------
reverse_ip() {
    msg_header "Reverse IP Lookup"
    get_arg_or_prompt "${1:-}" "Enter IP address: "; ip="$REPLY_VAL"
    require_cmd dig || return 1

    LOG_FILE="$LOG_DIR/reverse_ip_$(timestamp).txt"
    msg_info "Reverse (PTR) lookup for $ip..."
    result=$(dig +short -x "$ip")
    if [ -n "$result" ]; then
        printf '%s\n' "$result" | tee "$LOG_FILE"
    else
        msg_err "No PTR record found for $ip"
        printf 'No PTR record for %s\n' "$ip" > "$LOG_FILE"
    fi
}

# ---------------------------------------------------------------------------
# Tool 9: Traceroute (falls back to tracepath, which needs no root)
# ---------------------------------------------------------------------------
trace_route() {
    msg_header "Traceroute"
    get_arg_or_prompt "${1:-}" "Enter target: "; target="$REPLY_VAL"

    LOG_FILE="$LOG_DIR/traceroute_$(timestamp).txt"
    if command -v traceroute >/dev/null 2>&1; then
        msg_info "Tracing route to $target..."
        traceroute "$target" 2>&1 | tee "$LOG_FILE"
    elif command -v tracepath >/dev/null 2>&1; then
        msg_info "'traceroute' not found, using 'tracepath' (no root needed)..."
        tracepath "$target" 2>&1 | tee "$LOG_FILE"
    else
        msg_err "Neither traceroute nor tracepath is installed. Install with: $INSTALL_CMD traceroute"
        return 1
    fi
}

# ---------------------------------------------------------------------------
# Tool 10: Network Ping Sweep (parallel)
# ---------------------------------------------------------------------------
ping_sweep() {
    msg_header "Network Ping Sweep"
    get_arg_or_prompt "${1:-}" "Enter network (e.g., 192.168.1 or 192.168.1.0/24): "; network="$REPLY_VAL"
    network="${network%/*}"
    network="${network%.}"
    require_cmd ping || return 1

    LOG_FILE="$LOG_DIR/ping_sweep_$(timestamp).txt"
    : > "$LOG_FILE"
    msg_info "Sweeping ${network}.0/24 (parallel, up to $MAX_PARALLEL at a time)..."

    for i in $(seq 1 254); do
        (
            if ping -c 1 -W 1 "${network}.${i}" >/dev/null 2>&1; then
                printf "${GREEN}[+] %s.%s is up${NC}\n" "$network" "$i"
                printf '%s.%s is up\n' "$network" "$i" >> "$LOG_FILE"
            fi
        ) &
        while [ "$(jobs -rp | wc -l)" -ge "$MAX_PARALLEL" ]; do wait -n 2>/dev/null; done
    done
    wait
    msg_ok "Done. Results in $LOG_FILE"
}

# ---------------------------------------------------------------------------
# Tool 11: Web Technology Fingerprinting
# ---------------------------------------------------------------------------
web_fingerprint() {
    msg_header "Web Technology Fingerprinting"
    get_arg_or_prompt "${1:-}" "Enter URL: "; url="$REPLY_VAL"
    require_cmd curl || return 1

    LOG_FILE="$LOG_DIR/fingerprint_$(timestamp).txt"
    msg_info "Fingerprinting $url..."
    headers=$(curl -s -I --max-time 15 -A "$UA" "$url")
    : > "$LOG_FILE"
    for label in "Server:" "X-Powered-By:" "Set-Cookie:"; do
        echo "=== $label ===" | tee -a "$LOG_FILE"
        printf '%s\n' "$headers" | grep -i "$label" | tee -a "$LOG_FILE"
        echo "" | tee -a "$LOG_FILE"
    done
}

# ---------------------------------------------------------------------------
# Tool 12: Email Validator
# ---------------------------------------------------------------------------
email_validator() {
    msg_header "Email Validator"
    get_arg_or_prompt "${1:-}" "Enter email address: "; email="$REPLY_VAL"
    require_cmd dig || return 1

    LOG_FILE="$LOG_DIR/email_validate_$(timestamp).txt"
    case "$email" in
        *@*.*) : ;;
        *) msg_err "Malformed email address (expected user@domain.tld)."; return 1 ;;
    esac
    domain="${email#*@}"

    msg_info "Validating $email (domain: $domain)..."
    if [ -n "$(dig +short "$domain")" ]; then
        msg_ok "Domain $domain resolves."
        mx=$(dig "$domain" MX +short)
        if [ -n "$mx" ]; then
            msg_ok "MX records found - domain can receive mail:"
            printf '%s\n' "$mx" | tee "$LOG_FILE"
        else
            msg_err "No MX records - domain likely cannot receive mail directly."
            printf 'No MX records for %s\n' "$domain" | tee "$LOG_FILE"
        fi
    else
        msg_err "Domain $domain does not resolve."
        printf 'Domain %s does not resolve\n' "$domain" | tee "$LOG_FILE"
    fi
}

# ---------------------------------------------------------------------------
# Tool 13: IP Geolocation (HTTPS by default now)
# ---------------------------------------------------------------------------
ip_geolocation() {
    msg_header "IP Geolocation"
    printf 'Enter IP address (or press Enter for your own IP): '
    read -r ip
    require_cmd curl || return 1

    LOG_FILE="$LOG_DIR/geolocation_$(timestamp).txt"
    msg_info "Querying ipwho.is over HTTPS..."
    response=$(curl -s --max-time 10 "https://ipwho.is/${ip}")
    if [ -z "$response" ]; then
        msg_err "ipwho.is unreachable, falling back to ip-api.com (HTTP only)."
        response=$(curl -s --max-time 10 "http://ip-api.com/json/${ip}")
    fi

    if command -v python3 >/dev/null 2>&1; then
        printf '%s' "$response" | python3 -m json.tool 2>/dev/null | tee "$LOG_FILE" \
            || printf '%s\n' "$response" | tee "$LOG_FILE"
    else
        printf '%s\n' "$response" | tee "$LOG_FILE"
    fi
}

# ---------------------------------------------------------------------------
# Tool 14: robots.txt Analyzer (tries HTTPS, falls back to HTTP)
# ---------------------------------------------------------------------------
robots_analyzer() {
    msg_header "robots.txt Analyzer"
    get_arg_or_prompt "${1:-}" "Enter domain (e.g., example.com): "; domain="$REPLY_VAL"
    domain="${domain#http://}"; domain="${domain#https://}"; domain="${domain%%/*}"
    require_cmd curl || return 1

    LOG_FILE="$LOG_DIR/robots_$(timestamp).txt"
    msg_info "Fetching robots.txt for $domain over HTTPS..."
    code=$(curl -s -o "$LOG_FILE" -w "%{http_code}" --max-time 10 -A "$UA" "https://$domain/robots.txt")
    if [ "$code" != "200" ]; then
        msg_info "HTTPS returned $code, trying HTTP..."
        code=$(curl -s -o "$LOG_FILE" -w "%{http_code}" --max-time 10 -A "$UA" "http://$domain/robots.txt")
    fi
    if [ "$code" = "200" ]; then
        cat "$LOG_FILE"
    else
        msg_err "Could not retrieve robots.txt (last status: $code)"
    fi
}

# ---------------------------------------------------------------------------
# Tool 15: Directory Fuzzer (parallel, soft-404 aware, custom wordlist)
# ---------------------------------------------------------------------------
dir_fuzzer() {
    msg_header "Directory Fuzzer"
    get_arg_or_prompt "${1:-}" "Enter URL (with http/https): "; url="$REPLY_VAL"
    url="${url%/}"
    require_cmd curl || return 1

    LOG_FILE="$LOG_DIR/dirfuzz_$(timestamp).txt"
    : > "$LOG_FILE"

    rand="awp$$nonexist"
    baseline=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 -A "$UA" "$url/$rand/")
    msg_info "Baseline status for a nonexistent path: $baseline"
    msg_info "Fuzzing directories on $url (parallel, up to $MAX_PARALLEL at a time)..."

    while read -r dir; do
        [ -z "$dir" ] && continue
        (
            code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 8 -A "$UA" "$url/$dir/")
            if [ "$code" != "404" ] && [ "$code" != "$baseline" ]; then
                line="Found: $url/$dir/ (Status: $code)"
                printf "${GREEN}[+] %s${NC}\n" "$line"
                printf '%s\n' "$line" >> "$LOG_FILE"
            fi
        ) &
        while [ "$(jobs -rp | wc -l)" -ge "$MAX_PARALLEL" ]; do wait -n 2>/dev/null; done
    done < <(wordlist_or_default "${2:-}" directories.txt)
    wait
    msg_ok "Done. Results in $LOG_FILE"
}

# ---------------------------------------------------------------------------
# Tool 16: Network Interface Info (falls back when 'ip' is unavailable)
# ---------------------------------------------------------------------------
netinfo() {
    msg_header "Network Interface Information"
    LOG_FILE="$LOG_DIR/netinfo_$(timestamp).txt"
    : > "$LOG_FILE"
    msg_info "Gathering network info..."

    log_section "=== Interfaces ==="
    if command -v ip >/dev/null 2>&1; then
        ip addr show 2>&1 | tee -a "$LOG_FILE"
    elif command -v ifconfig >/dev/null 2>&1; then
        ifconfig 2>&1 | tee -a "$LOG_FILE"
    else
        msg_err "Neither 'ip' nor 'ifconfig' found."
    fi

    log_section ""
    log_section "=== Routing Table ==="
    if command -v ip >/dev/null 2>&1; then
        ip route show 2>&1 | tee -a "$LOG_FILE"
    elif command -v route >/dev/null 2>&1; then
        route -n 2>&1 | tee -a "$LOG_FILE"
    else
        msg_err "No routing table tool found."
    fi

    log_section ""
    log_section "=== DNS Servers ==="
    if [ -r /etc/resolv.conf ]; then
        cat /etc/resolv.conf 2>&1 | tee -a "$LOG_FILE"
    elif command -v getprop >/dev/null 2>&1; then
        msg_info "Android system detected - reading net.dns properties instead of resolv.conf."
        for p in net.dns1 net.dns2; do
            val=$(getprop "$p" 2>/dev/null)
            [ -n "$val" ] && printf '%s: %s\n' "$p" "$val" | tee -a "$LOG_FILE"
        done
    else
        msg_err "No DNS configuration source found."
    fi
}

# ---------------------------------------------------------------------------
# Tool 17: HTTP Methods Checker
# ---------------------------------------------------------------------------
http_methods() {
    msg_header "HTTP Methods Checker"
    get_arg_or_prompt "${1:-}" "Enter URL: "; url="$REPLY_VAL"
    require_cmd curl || return 1

    LOG_FILE="$LOG_DIR/http_methods_$(timestamp).txt"
    msg_info "Checking allowed HTTP methods for $url..."
    result=$(curl -s -i -X OPTIONS --max-time 15 -A "$UA" "$url" | grep -i "allow:")
    if [ -n "$result" ]; then
        printf '%s\n' "$result" | tee "$LOG_FILE"
    else
        msg_err "No 'Allow' header returned (OPTIONS may be disabled)."
    fi
}

# ---------------------------------------------------------------------------
# Tool 18: Banner Grabber
# ---------------------------------------------------------------------------
banner_grab() {
    msg_header "Banner Grabber"
    get_arg_or_prompt "${1:-}" "Enter IP/hostname: "; targethost="$REPLY_VAL"
    get_arg_or_prompt "${2:-}" "Enter port: "; port="$REPLY_VAL"
    require_cmd nc || return 1

    LOG_FILE="$LOG_DIR/banner_$(timestamp).txt"
    msg_info "Grabbing banner from $targethost:$port..."
    (echo "" | nc -w 3 "$targethost" "$port") | tee "$LOG_FILE"
}

# ---------------------------------------------------------------------------
# Tool 19: Web Scraper
# ---------------------------------------------------------------------------
web_scraper() {
    msg_header "Basic Web Scraper"
    get_arg_or_prompt "${1:-}" "Enter URL to scrape: "; url="$REPLY_VAL"
    require_cmd curl || return 1

    LOG_FILE="$LOG_DIR/scrape_$(timestamp).html"
    msg_info "Scraping $url..."
    curl -s --max-time 20 -A "$UA" "$url" > "$LOG_FILE"
    msg_ok "Content saved to $LOG_FILE"
}

# ---------------------------------------------------------------------------
# Tool 20: Open Ports Check (parallel)
# ---------------------------------------------------------------------------
open_ports_check() {
    msg_header "Common Open Ports Check"
    get_arg_or_prompt "${1:-}" "Enter target IP/hostname: "; target="$REPLY_VAL"
    require_cmd nc || return 1

    LOG_FILE="$LOG_DIR/open_ports_$(timestamp).txt"
    : > "$LOG_FILE"
    msg_info "Checking common ports on $target (parallel)..."

    for port in 21 22 23 25 53 80 110 143 443 445 3306 3389 5432 8080 8443; do
        (
            if nc -z -w 2 "$target" "$port" 2>/dev/null; then
                printf "${GREEN}[+] Port %s is OPEN${NC}\n" "$port"
                printf 'Port %s is OPEN\n' "$port" >> "$LOG_FILE"
            fi
        ) &
        while [ "$(jobs -rp | wc -l)" -ge "$MAX_PARALLEL" ]; do wait -n 2>/dev/null; done
    done
    wait
    msg_ok "Done. Results in $LOG_FILE"
}

# ---------------------------------------------------------------------------
# CLI mode (non-interactive, scriptable)
# ---------------------------------------------------------------------------
print_help() {
    cat <<EOF
AlpineWolfPack v${VERSION} - recon/pentest toolkit for Alpine Linux (iSH) and Termux (Android)

Usage:
  $0                        interactive menu
  $0 <tool> [args...]       run one tool directly, no prompts

Tools (number or name both work):
   1  portscan    <target> <ports>     e.g. portscan 10.0.0.5 1-1000
   2  service     <target>
   3  dns         <domain>
   4  whois       <target>
   5  subdomains  <domain> [wordlist]
   6  headers     <url>
   7  ssl         <domain> [port]
   8  reverseip   <ip>
   9  traceroute  <target>
  10  pingsweep   <network, e.g. 192.168.1>
  11  fingerprint <url>
  12  email       <address>
  13  geoip       [ip]
  14  robots      <domain>
  15  dirfuzz     <url> [wordlist]
  16  netinfo
  17  httpmethods <url>
  18  banner      <host> <port>
  19  scrape      <url>
  20  openports   <target>
  21  deps                              check/report missing dependencies

Wordlists default to ~/alpinewolfpack-tools/{subdomains,directories}.txt
(created on first run) - edit them to permanently customize, or pass a
one-off wordlist path as the 2nd argument.

Env vars:
  MAX_PARALLEL=32   raise/lower concurrent lookups for sweeps/fuzzing (default 16)

Termux setup:
  pkg update && pkg install bash curl wget nmap dnsutils whois netcat-openbsd \\
      python openssl-tool git inetutils
  ./alpinewolfpack.sh dns example.com
  ./alpinewolfpack.sh portscan 192.168.1.1 1-1000

iSH (Alpine) setup:
  apk update && apk add bash curl wget nmap bind-tools whois netcat-openbsd \\
      python3 openssl git
EOF
}

run_cli() {
    local cmd="$1"; shift
    case "$cmd" in
        1|portscan)    port_scan "$@" ;;
        2|service)     service_detect "$@" ;;
        3|dns)         dns_enum "$@" ;;
        4|whois)       whois_lookup "$@" ;;
        5|subdomains)  subdomain_finder "$@" ;;
        6|headers)     header_analysis "$@" ;;
        7|ssl)         ssl_info "$@" ;;
        8|reverseip)   reverse_ip "$@" ;;
        9|traceroute)  trace_route "$@" ;;
        10|pingsweep)  ping_sweep "$@" ;;
        11|fingerprint) web_fingerprint "$@" ;;
        12|email)      email_validator "$@" ;;
        13|geoip)      ip_geolocation "$@" ;;
        14|robots)     robots_analyzer "$@" ;;
        15|dirfuzz)    dir_fuzzer "$@" ;;
        16|netinfo)    netinfo ;;
        17|httpmethods) http_methods "$@" ;;
        18|banner)     banner_grab "$@" ;;
        19|scrape)     web_scraper "$@" ;;
        20|openports)  open_ports_check "$@" ;;
        21|deps)       check_dependencies ;;
        -h|--help|help) print_help ;;
        *) msg_err "Unknown command: $cmd"; echo; print_help; exit 1 ;;
    esac
}

# ---------------------------------------------------------------------------
# Interactive Main Menu
# ---------------------------------------------------------------------------
main_menu() {
    while true; do
        banner
        printf "${BLUE}Select a tool:${NC}\n\n"
        echo "1.  Port Scanner"
        echo "2.  Service Version Detection"
        echo "3.  DNS Enumeration"
        echo "4.  WHOIS Lookup"
        echo "5.  Subdomain Finder"
        echo "6.  HTTP Header Analysis"
        echo "7.  SSL/TLS Certificate Info"
        echo "8.  Reverse IP Lookup"
        echo "9.  Traceroute"
        echo "10. Network Ping Sweep"
        echo "11. Web Technology Fingerprinting"
        echo "12. Email Validator"
        echo "13. IP Geolocation"
        echo "14. robots.txt Analyzer"
        echo "15. Directory Fuzzer"
        echo "16. Network Interface Info"
        echo "17. HTTP Methods Checker"
        echo "18. Banner Grabber"
        echo "19. Web Scraper"
        echo "20. Open Ports Check"
        echo ""
        echo "21. Check Dependencies"
        echo "0.  Exit"
        printf "\n${YELLOW}Logs saved to: %s${NC}\n" "$LOG_DIR"

        printf "\nSelect option: "
        read -r choice

        case "$choice" in
            1) port_scan ;;
            2) service_detect ;;
            3) dns_enum ;;
            4) whois_lookup ;;
            5) subdomain_finder ;;
            6) header_analysis ;;
            7) ssl_info ;;
            8) reverse_ip ;;
            9) trace_route ;;
            10) ping_sweep ;;
            11) web_fingerprint ;;
            12) email_validator ;;
            13) ip_geolocation ;;
            14) robots_analyzer ;;
            15) dir_fuzzer ;;
            16) netinfo ;;
            17) http_methods ;;
            18) banner_grab ;;
            19) web_scraper ;;
            20) open_ports_check ;;
            21) check_dependencies ;;
            0) printf "${GREEN}Goodbye!${NC}\n"; exit 0 ;;
            *) msg_err "Invalid option" ;;
        esac

        printf "\n${YELLOW}Press Enter to continue...${NC}\n"
        read -r dummy
    done
}

# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------
detect_env
init_wordlists

if [ "$#" -gt 0 ]; then
    run_cli "$@"
else
    main_menu
fi
