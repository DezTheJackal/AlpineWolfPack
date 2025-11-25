#!/bin/sh

# AlpineWolfPack - Penetration Testing Toolkit for iSH
# Developed by DezTheJackal
# For authorized testing and educational purposes only
# Created for Alpine Linux on iSH (iOS)

VERSION="1.0"
TOOLS_DIR="$HOME/alpinewolfpack-tools"
LOG_DIR="$HOME/alpinewolfpack-logs"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

mkdir -p "$TOOLS_DIR" "$LOG_DIR"

banner() {
    clear
    printf "${BLUE}"
    echo "================================================="
    echo "         AlpineWolfPack v${VERSION}"
    echo "         Developed by DezTheJackal"
    echo "         For Authorized Testing Only"
    echo "================================================="
    printf "${NC}\n"
}

check_dependencies() {
    printf "${YELLOW}[*] Checking dependencies...${NC}\n"
    
    for dep in curl wget nmap whois dig host netcat python3; do
        if ! command -v "$dep" >/dev/null 2>&1; then
            printf "${RED}[-] $dep not found. Install with: apk add $dep${NC}\n"
        fi
    done
}

# Tool 1: Port Scanner
port_scan() {
    printf "${GREEN}[+] Port Scanner${NC}\n"
    printf "Enter target IP/hostname: "
    read target
    printf "Enter port range (e.g., 1-1000): "
    read ports
    
    printf "${YELLOW}[*] Scanning $target ports $ports...${NC}\n"
    nmap -p "$ports" "$target" | tee "$LOG_DIR/portscan_$(date +%Y%m%d_%H%M%S).txt"
}

# Tool 2: Service Version Detection
service_detect() {
    printf "${GREEN}[+] Service Version Detection${NC}\n"
    printf "Enter target IP/hostname: "
    read target
    
    printf "${YELLOW}[*] Detecting services on $target...${NC}\n"
    nmap -sV "$target" | tee "$LOG_DIR/services_$(date +%Y%m%d_%H%M%S).txt"
}

# Tool 3: DNS Enumeration
dns_enum() {
    printf "${GREEN}[+] DNS Enumeration${NC}\n"
    printf "Enter domain: "
    read domain
    
    printf "${YELLOW}[*] Gathering DNS records for $domain...${NC}\n"
    LOG_FILE="$LOG_DIR/dns_enum_$(date +%Y%m%d_%H%M%S).txt"
    
    echo "=== A Records ===" | tee "$LOG_FILE"
    dig "$domain" A +short | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
    echo "=== MX Records ===" | tee -a "$LOG_FILE"
    dig "$domain" MX +short | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
    echo "=== NS Records ===" | tee -a "$LOG_FILE"
    dig "$domain" NS +short | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
    echo "=== TXT Records ===" | tee -a "$LOG_FILE"
    dig "$domain" TXT +short | tee -a "$LOG_FILE"
}

# Tool 4: WHOIS Lookup
whois_lookup() {
    printf "${GREEN}[+] WHOIS Lookup${NC}\n"
    printf "Enter domain or IP: "
    read target
    
    printf "${YELLOW}[*] WHOIS lookup for $target...${NC}\n"
    whois "$target" | tee "$LOG_DIR/whois_$(date +%Y%m%d_%H%M%S).txt"
}

# Tool 5: Subdomain Finder
subdomain_finder() {
    printf "${GREEN}[+] Subdomain Finder${NC}\n"
    printf "Enter domain: "
    read domain
    
    LOG_FILE="$LOG_DIR/subdomains_$(date +%Y%m%d_%H%M%S).txt"
    printf "${YELLOW}[*] Finding subdomains for $domain...${NC}\n"
    
    for sub in www mail ftp admin blog dev staging api portal vpn; do
        if host "$sub.$domain" >/dev/null 2>&1; then
            printf "${GREEN}[+] Found: $sub.$domain${NC}\n" | tee -a "$LOG_FILE"
            host "$sub.$domain" | tee -a "$LOG_FILE"
        fi
    done
}

# Tool 6: HTTP Header Analysis
header_analysis() {
    printf "${GREEN}[+] HTTP Header Analysis${NC}\n"
    printf "Enter URL (with http/https): "
    read url
    
    printf "${YELLOW}[*] Analyzing headers for $url...${NC}\n"
    curl -I -L "$url" | tee "$LOG_DIR/headers_$(date +%Y%m%d_%H%M%S).txt"
}

# Tool 7: SSL/TLS Certificate Info
ssl_info() {
    printf "${GREEN}[+] SSL/TLS Certificate Information${NC}\n"
    printf "Enter domain: "
    read domain
    
    printf "${YELLOW}[*] Getting SSL info for $domain...${NC}\n"
    echo | openssl s_client -connect "$domain:443" -servername "$domain" 2>/dev/null | openssl x509 -noout -text | tee "$LOG_DIR/ssl_$(date +%Y%m%d_%H%M%S).txt"
}

# Tool 8: Reverse IP Lookup
reverse_ip() {
    printf "${GREEN}[+] Reverse IP Lookup${NC}\n"
    printf "Enter IP address: "
    read ip
    
    printf "${YELLOW}[*] Reverse lookup for $ip...${NC}\n"
    host "$ip" | tee "$LOG_DIR/reverse_ip_$(date +%Y%m%d_%H%M%S).txt"
}

# Tool 9: Traceroute
trace_route() {
    printf "${GREEN}[+] Traceroute${NC}\n"
    printf "Enter target: "
    read target
    
    printf "${YELLOW}[*] Tracing route to $target...${NC}\n"
    traceroute "$target" | tee "$LOG_DIR/traceroute_$(date +%Y%m%d_%H%M%S).txt"
}

# Tool 10: Network Ping Sweep
ping_sweep() {
    printf "${GREEN}[+] Network Ping Sweep${NC}\n"
    printf "Enter network (e.g., 192.168.1): "
    read network
    
    LOG_FILE="$LOG_DIR/ping_sweep_$(date +%Y%m%d_%H%M%S).txt"
    printf "${YELLOW}[*] Sweeping network $network.0/24...${NC}\n"
    
    i=1
    while [ $i -le 254 ]; do
        if ping -c 1 -W 1 "$network.$i" >/dev/null 2>&1; then
            printf "${GREEN}[+] $network.$i is up${NC}\n" | tee -a "$LOG_FILE"
        fi
        i=$((i + 1))
    done
}

# Tool 11: Web Technology Fingerprinting
web_fingerprint() {
    printf "${GREEN}[+] Web Technology Fingerprinting${NC}\n"
    printf "Enter URL: "
    read url
    
    LOG_FILE="$LOG_DIR/fingerprint_$(date +%Y%m%d_%H%M%S).txt"
    printf "${YELLOW}[*] Fingerprinting $url...${NC}\n"
    
    echo "=== Server Header ===" | tee "$LOG_FILE"
    curl -I "$url" 2>/dev/null | grep -i "server:" | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
    echo "=== X-Powered-By ===" | tee -a "$LOG_FILE"
    curl -I "$url" 2>/dev/null | grep -i "x-powered-by:" | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
    echo "=== Cookies ===" | tee -a "$LOG_FILE"
    curl -I "$url" 2>/dev/null | grep -i "set-cookie:" | tee -a "$LOG_FILE"
}

# Tool 12: Email Validator
email_validator() {
    printf "${GREEN}[+] Email Validator${NC}\n"
    printf "Enter email address: "
    read email
    
    domain=$(echo "$email" | cut -d'@' -f2)
    printf "${YELLOW}[*] Validating $email...${NC}\n"
    
    if host "$domain" >/dev/null 2>&1; then
        printf "${GREEN}[+] Domain $domain exists${NC}\n"
        dig "$domain" MX +short
    else
        printf "${RED}[-] Domain $domain does not exist${NC}\n"
    fi
}

# Tool 13: IP Geolocation
ip_geolocation() {
    printf "${GREEN}[+] IP Geolocation${NC}\n"
    printf "Enter IP address (or press enter for your IP): "
    read ip
    
    LOG_FILE="$LOG_DIR/geolocation_$(date +%Y%m%d_%H%M%S).txt"
    
    if [ -z "$ip" ]; then
        printf "${YELLOW}[*] Getting your IP location...${NC}\n"
        curl -s "http://ip-api.com/json/" | tee "$LOG_FILE"
    else
        printf "${YELLOW}[*] Getting location for $ip...${NC}\n"
        curl -s "http://ip-api.com/json/$ip" | tee "$LOG_FILE"
    fi
}

# Tool 14: robots.txt Analyzer
robots_analyzer() {
    printf "${GREEN}[+] robots.txt Analyzer${NC}\n"
    printf "Enter domain (e.g., example.com): "
    read domain
    
    printf "${YELLOW}[*] Fetching robots.txt for $domain...${NC}\n"
    curl -s "https://$domain/robots.txt" | tee "$LOG_DIR/robots_$(date +%Y%m%d_%H%M%S).txt"
}

# Tool 15: Directory Fuzzer (Basic)
dir_fuzzer() {
    printf "${GREEN}[+] Basic Directory Fuzzer${NC}\n"
    printf "Enter URL (with http/https): "
    read url
    
    LOG_FILE="$LOG_DIR/dirfuzz_$(date +%Y%m%d_%H%M%S).txt"
    printf "${YELLOW}[*] Fuzzing directories on $url...${NC}\n"
    
    for dir in admin login dashboard api backup temp uploads images css js; do
        status=$(curl -s -o /dev/null -w "%{http_code}" "$url/$dir/")
        if [ "$status" != "404" ]; then
            printf "${GREEN}[+] Found: $url/$dir/ (Status: $status)${NC}\n" | tee -a "$LOG_FILE"
        fi
    done
}

# Tool 16: Network Interface Info
netinfo() {
    printf "${GREEN}[+] Network Interface Information${NC}\n"
    
    LOG_FILE="$LOG_DIR/netinfo_$(date +%Y%m%d_%H%M%S).txt"
    printf "${YELLOW}[*] Gathering network info...${NC}\n"
    
    echo "=== Interfaces ===" | tee "$LOG_FILE"
    ip addr show | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
    echo "=== Routing Table ===" | tee -a "$LOG_FILE"
    ip route show | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
    echo "=== DNS Servers ===" | tee -a "$LOG_FILE"
    cat /etc/resolv.conf | tee -a "$LOG_FILE"
}

# Tool 17: HTTP Method Checker
http_methods() {
    printf "${GREEN}[+] HTTP Methods Checker${NC}\n"
    printf "Enter URL: "
    read url
    
    printf "${YELLOW}[*] Checking allowed HTTP methods for $url...${NC}\n"
    curl -i -X OPTIONS "$url" 2>/dev/null | grep -i "allow:" | tee "$LOG_DIR/http_methods_$(date +%Y%m%d_%H%M%S).txt"
}

# Tool 18: Banner Grabber
banner_grab() {
    printf "${GREEN}[+] Banner Grabber${NC}\n"
    printf "Enter IP/hostname: "
    read host
    printf "Enter port: "
    read port
    
    printf "${YELLOW}[*] Grabbing banner from $host:$port...${NC}\n"
    (echo "" | nc -w 3 "$host" "$port") | tee "$LOG_DIR/banner_$(date +%Y%m%d_%H%M%S).txt"
}

# Tool 19: Web Scraper
web_scraper() {
    printf "${GREEN}[+] Basic Web Scraper${NC}\n"
    printf "Enter URL to scrape: "
    read url
    
    printf "${YELLOW}[*] Scraping $url...${NC}\n"
    curl -s "$url" | tee "$LOG_DIR/scrape_$(date +%Y%m%d_%H%M%S).html"
    printf "${GREEN}[+] Content saved to log directory${NC}\n"
}

# Tool 20: Open Ports Check
open_ports_check() {
    printf "${GREEN}[+] Common Open Ports Check${NC}\n"
    printf "Enter target IP/hostname: "
    read target
    
    LOG_FILE="$LOG_DIR/open_ports_$(date +%Y%m%d_%H%M%S).txt"
    printf "${YELLOW}[*] Checking common ports on $target...${NC}\n"
    
    for port in 21 22 23 25 53 80 110 143 443 445 3306 3389 5432 8080 8443; do
        if nc -z -w 2 "$target" "$port" 2>/dev/null; then
            printf "${GREEN}[+] Port $port is OPEN${NC}\n" | tee -a "$LOG_FILE"
        fi
    done
}

# Main Menu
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
        printf "\n${YELLOW}Logs saved to: $LOG_DIR${NC}\n"
        
        printf "\nSelect option: "
        read choice
        
        case $choice in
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
            *) printf "${RED}Invalid option${NC}\n" ;;
        esac
        
        printf "\n${YELLOW}Press Enter to continue...${NC}\n"
        read dummy
    done
}

# Start
main_menu
