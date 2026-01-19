#!/bin/bash

# HTB Nmap Scanner Script
# Usage: ./htb_scan.sh <target_ip>

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if IP argument is provided
if [ $# -eq 0 ]; then
    echo -e "${RED}Usage: $0 <target_ip>${NC}"
    echo -e "${YELLOW}Example: $0 10.10.11.123${NC}"
    exit 1
fi

TARGET_IP=$1
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
OUTPUT_DIR="nmap_${TARGET_IP}_${TIMESTAMP}"

# Create output directory
mkdir -p "$OUTPUT_DIR"
echo -e "${BLUE}[*] Created output directory: $OUTPUT_DIR${NC}"

# Stage 1: Quick scan of common ports
echo -e "${GREEN}[+] Stage 1: Quick scan of top 1000 ports${NC}"
nmap -sC -sV --top-ports=1000 --min-rate=1000 -oN "$OUTPUT_DIR/quick_scan.txt" "$TARGET_IP"

# Stage 2: Full port scan in background
echo -e "${GREEN}[+] Stage 2: Full port scan (running in background)${NC}"
nmap -p- --min-rate=1000 -oN "$OUTPUT_DIR/all_ports.txt" "$TARGET_IP" &
FULL_SCAN_PID=$!

# Wait a moment for the full scan to start
sleep 5

# Extract open ports from quick scan
echo -e "${GREEN}[+] Extracting open ports from quick scan...${NC}"
OPEN_PORTS=$(grep -oP '\d+/tcp\s+open' "$OUTPUT_DIR/quick_scan.txt" | cut -d'/' -f1 | tr '\n' ',' | sed 's/,$//')

if [ -n "$OPEN_PORTS" ]; then
    echo -e "${YELLOW}[*] Open ports found in quick scan: $OPEN_PORTS${NC}"
    
    # Stage 3: Detailed scan of discovered ports
    echo -e "${GREEN}[+] Stage 3: Detailed scan of discovered ports${NC}"
    nmap -sC -sV -p "$OPEN_PORTS" -oN "$OUTPUT_DIR/detailed_scan.txt" "$TARGET_IP"
else
    echo -e "${RED}[-] No open ports found in quick scan${NC}"
fi

# Check if full scan is still running
if kill -0 $FULL_SCAN_PID 2>/dev/null; then
    echo -e "${YELLOW}[*] Full port scan still running in background (PID: $FULL_SCAN_PID)${NC}"
    echo -e "${YELLOW}[*] Use 'wait $FULL_SCAN_PID' to wait for completion${NC}"
    echo -e "${YELLOW}[*] Or check progress with: 'ps aux | grep $FULL_SCAN_PID'${NC}"
else
    echo -e "${GREEN}[+] Full port scan completed${NC}"
    
    # Extract all open ports and run final detailed scan
    ALL_OPEN_PORTS=$(grep -oP '\d+/tcp\s+open' "$OUTPUT_DIR/all_ports.txt" | cut -d'/' -f1 | tr '\n' ',' | sed 's/,$//')
    
    if [ -n "$ALL_OPEN_PORTS" ] && [ "$ALL_OPEN_PORTS" != "$OPEN_PORTS" ]; then
        echo -e "${GREEN}[+] Running final detailed scan on all discovered ports: $ALL_OPEN_PORTS${NC}"
        nmap -sC -sV -p "$ALL_OPEN_PORTS" -oN "$OUTPUT_DIR/final_detailed_scan.txt" "$TARGET_IP"
    fi
fi

# UDP scan
echo -e "${GREEN}[+] Running UDP scan on top 100 ports${NC}"
nmap -sU --top-ports=100 --min-rate=1000 -oN "$OUTPUT_DIR/udp_scan.txt" "$TARGET_IP" &

# Summary
echo -e "${BLUE}[*] Scan Summary:${NC}"
echo -e "${BLUE}[*] Target: $TARGET_IP${NC}"
echo -e "${BLUE}[*] Output Directory: $OUTPUT_DIR${NC}"
echo -e "${BLUE}[*] Files created:${NC}"
echo -e "    - quick_scan.txt (top 1000 ports)"
echo -e "    - all_ports.txt (all 65535 ports)"
echo -e "    - detailed_scan.txt (detailed scan of open ports)"
echo -e "    - udp_scan.txt (UDP scan)"

if [ -n "$OPEN_PORTS" ]; then
    echo -e "${GREEN}[+] Open TCP ports: $OPEN_PORTS${NC}"
fi

echo -e "${YELLOW}[*] Check the output directory for all results${NC}"
