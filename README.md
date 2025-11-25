# 🐺 AlpineWolfPack

**Developed by DezTheJackal**

A lightweight penetration testing toolkit designed specifically for Alpine Linux running on iSH (iOS). AlpineWolfPack provides 20 essential security testing tools in a simple, easy-to-use menu-driven interface.

## ⚠️ Legal Disclaimer

**FOR AUTHORIZED TESTING AND EDUCATIONAL PURPOSES ONLY**

This toolkit is intended for:
- Authorized penetration testing
- Security research and education
- Testing systems you own or have explicit written permission to test

**Unauthorized access to computer systems is illegal.** Always obtain proper authorization before conducting any security testing.

## 🎯 Features

AlpineWolfPack includes 20 powerful tools organized into categories:

### 🔍 Network Reconnaissance
- **Port Scanner** - Scan target systems for open ports
- **Service Version Detection** - Identify services and versions running on ports
- **Network Ping Sweep** - Discover active hosts on a network
- **Traceroute** - Map the network path to a target
- **Open Ports Check** - Quick scan of common ports

### 🌐 DNS & Domain Tools
- **DNS Enumeration** - Gather DNS records (A, MX, NS, TXT, SOA)
- **WHOIS Lookup** - Domain registration information
- **Subdomain Finder** - Discover subdomains
- **Reverse IP Lookup** - Find hostname from IP address
- **Email Validator** - Verify email domain validity

### 🔐 Web Application Testing
- **HTTP Header Analysis** - Examine server headers
- **SSL/TLS Certificate Info** - Inspect SSL certificates
- **Web Technology Fingerprinting** - Identify web technologies in use
- **HTTP Methods Checker** - Check allowed HTTP methods
- **robots.txt Analyzer** - View site's robots.txt file
- **Directory Fuzzer** - Discover hidden directories

### 📡 Information Gathering
- **IP Geolocation** - Find geographic location of IP addresses
- **Banner Grabber** - Capture service banners
- **Web Scraper** - Download and save web content
- **Network Interface Info** - Display local network configuration

## 📦 Installation

### Prerequisites

First, install the required dependencies in Alpine Linux (iSH):

```sh
apk update
apk add bash curl wget nmap bind-tools whois netcat-openbsd python3 openssl git
```

### Install AlpineWolfPack

**Option 1: Git Clone**
```sh
git clone https://github.com/YOUR-USERNAME/AlpineWolfPack.git
cd AlpineWolfPack
chmod +x alpinewolfpack.sh
```

**Option 2: Direct Download**
```sh
curl -o alpinewolfpack.sh https://raw.githubusercontent.com/YOUR-USERNAME/AlpineWolfPack/main/alpinewolfpack.sh
chmod +x alpinewolfpack.sh
```

## 🚀 Usage

### Starting AlpineWolfPack

Run the toolkit:
```sh
./alpinewolfpack.sh
```

Or with sh:
```sh
sh alpinewolfpack.sh
```

### Main Menu

Once launched, you'll see the main menu with 20 numbered options. Simply enter the number corresponding to the tool you want to use.

```
=================================================
         AlpineWolfPack v1.0
         Developed by DezTheJackal
         For Authorized Testing Only
=================================================

Select a tool:

1.  Port Scanner
2.  Service Version Detection
3.  DNS Enumeration
...
20. Open Ports Check

21. Check Dependencies
0.  Exit
```

### Example Usage

#### Port Scanning
1. Select option `1` (Port Scanner)
2. Enter target: `example.com` or `192.168.1.1`
3. Enter port range: `1-1000` or `80,443,8080`
4. Results will be displayed and saved to logs

#### DNS Enumeration
1. Select option `3` (DNS Enumeration)
2. Enter domain: `example.com`
3. View A, MX, NS, TXT, and SOA records

#### Web Scraping
1. Select option `19` (Web Scraper)
2. Enter URL: `https://example.com`
3. Content saved to log directory

## 📁 Log Files

All tool outputs are automatically saved to:
```
~/alpinewolfpack-logs/
```

Log files are timestamped for easy organization:
- `portscan_20241125_143052.txt`
- `dns_enum_20241125_143120.txt`
- `whois_20241125_143145.txt`

## ⚙️ Tool Details

### Port Scanner
Scans specified ports on a target system using nmap.
- **Input**: Target IP/hostname, port range
- **Output**: Open ports and services

### Service Version Detection
Identifies services and their versions running on open ports.
- **Input**: Target IP/hostname
- **Output**: Detailed service information

### DNS Enumeration
Gathers all DNS records for a domain.
- **Input**: Domain name
- **Output**: A, MX, NS, TXT, SOA records

### WHOIS Lookup
Retrieves domain registration information.
- **Input**: Domain or IP
- **Output**: Registrar, creation date, nameservers, etc.

### Subdomain Finder
Tests common subdomains to find active ones.
- **Input**: Domain name
- **Output**: List of discovered subdomains

### HTTP Header Analysis
Examines HTTP response headers from a web server.
- **Input**: URL
- **Output**: Server headers, cookies, redirects

### SSL/TLS Certificate Info
Displays SSL certificate details.
- **Input**: Domain name
- **Output**: Certificate issuer, validity, algorithms

### IP Geolocation
Finds geographic location of an IP address.
- **Input**: IP address (or blank for your IP)
- **Output**: Country, region, city, ISP, coordinates

### Banner Grabber
Captures service banners from open ports.
- **Input**: IP/hostname and port
- **Output**: Service banner information

### Directory Fuzzer
Tests common directory names on web servers.
- **Input**: Base URL
- **Output**: Found directories with HTTP status codes

## 🔧 Troubleshooting

### Syntax Errors
If you encounter syntax errors, ensure you're using the correct shell:
```sh
sh alpinewolfpack.sh
```

### Permission Denied
Make the script executable:
```sh
chmod +x alpinewolfpack.sh
```

### Missing Dependencies
Run the dependency checker:
```sh
./alpinewolfpack.sh
# Select option 21
```

Then install missing packages:
```sh
apk add <missing-package>
```

### Limited Functionality on iOS
Due to iOS sandboxing, some networking features may be limited:
- Raw socket operations may not work
- Wireless tools are unavailable
- Some scans may be slower than on traditional Linux

## 📱 iOS/iSH Specific Notes

- **Network Restrictions**: iOS limits certain network operations
- **Battery Usage**: Intensive scans may drain battery quickly
- **Background Limitations**: iSH may pause when backgrounded
- **Storage**: Logs stored in iSH's sandboxed filesystem

## 🤝 Contributing

Feel free to fork, modify, and submit pull requests. Always ensure any additions comply with ethical hacking guidelines and are for authorized testing only.

## 📄 License

This tool is provided as-is for educational and authorized testing purposes. Use responsibly and legally.

## 👤 Author

**DezTheJackal**

Created for the security research and penetration testing community.

## 🔗 Resources

- [iSH Shell](https://ish.app/)
- [Alpine Linux](https://alpinelinux.org/)
- [Nmap Documentation](https://nmap.org/book/man.html)
- [OWASP Testing Guide](https://owasp.org/www-project-web-security-testing-guide/)

---

**Remember**: With great power comes great responsibility. Always get permission before testing systems you don't own. 🐺

**Version**: 1.0  
**Developed by**: DezTheJackal  
**Platform**: Alpine Linux (iSH on iOS)
