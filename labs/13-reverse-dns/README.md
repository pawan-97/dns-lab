# Lab 13: Reverse DNS

## 🎯 Objective
Master PTR records, in-addr.arpa zones, and understand why reverse DNS is critical for email and security.

---

## 📖 Theory

### How Reverse DNS Works
```
Forward: www.lab.dns    → 172.25.0.50   (A record)
Reverse: 172.25.0.50   → www.lab.dns   (PTR record)

IP Address:     172.25.0.50
Reversed:       50.0.25.172
Zone:           50.0.25.172.in-addr.arpa
```

### Why Reverse DNS Matters
| Use Case | Why |
|----------|-----|
| **Email servers** | Required by most receiving servers; no PTR = spam |
| **SSH/FTP logging** | `sshd` does PTR lookups on connecting IPs |
| **Security auditing** | Identify the hostname of suspicious IPs |
| **Network diagnostics** | `traceroute` shows hostnames via PTR |
| **Spam filtering** | PTR must match forward DNS (FCrDNS) |

### Forward-Confirmed Reverse DNS (FCrDNS)
```
1. IP 172.25.0.50 → PTR lookup → www.lab.dns
2. www.lab.dns     → A lookup  → 172.25.0.50
3. If IP matches → FCrDNS PASS ✅
4. If IP differs → FCrDNS FAIL ❌ (suspicious!)
```

---

## 🧪 Hands-On Exercises

### Exercise 13.1: Basic Reverse Lookups
```bash
docker exec -it dns-client bash -l

# Use dig -x for reverse lookups
dig @172.25.0.10 -x 172.25.0.50 +noall +answer
dig @172.25.0.10 -x 172.25.0.10 +noall +answer
dig @172.25.0.10 -x 172.25.0.60 +noall +answer
dig @172.25.0.10 -x 172.25.0.100 +noall +answer

# Manual reverse notation
dig @172.25.0.10 50.0.25.172.in-addr.arpa PTR +short
```

### Exercise 13.2: Full Reverse Zone Exploration
```bash
# List all PTR records in the reverse zone
dig @172.25.0.10 0.25.172.in-addr.arpa AXFR 2>/dev/null || \
    echo "Zone transfer may be restricted"

# Query individual records
for ip in 10 11 20 30 50 51 60 70 100; do
    PTR=$(dig @172.25.0.10 -x 172.25.0.$ip +short)
    echo "172.25.0.$ip → $PTR"
done
```

### Exercise 13.3: Forward-Confirmed Reverse DNS
```bash
# FCrDNS check: does reverse match forward?
check_fcrdns() {
    local ip=$1
    local ptr=$(dig @172.25.0.10 -x $ip +short)
    local fwd=$(dig @172.25.0.10 $ptr A +short 2>/dev/null)
    
    echo "IP: $ip"
    echo "  PTR: $ptr"
    echo "  Forward: $fwd"
    if [ "$fwd" = "$ip" ]; then
        echo "  FCrDNS: ✅ PASS"
    else
        echo "  FCrDNS: ❌ FAIL"
    fi
    echo ""
}

check_fcrdns 172.25.0.50
check_fcrdns 172.25.0.10
check_fcrdns 172.25.0.60
```

### Exercise 13.4: Reverse DNS for Email Verification
```bash
# Email servers REQUIRE proper reverse DNS

# Check our mail server's PTR
dig @172.25.0.10 -x 172.25.0.60 +short
# Should return: mail.lab.dns.

# Verify forward matches
dig @172.25.0.10 mail.lab.dns A +short
# Should return: 172.25.0.60

# This forward/reverse match is critical for email deliverability
echo "Email PTR check:"
echo "  IP: 172.25.0.60"
echo "  PTR: $(dig @172.25.0.10 -x 172.25.0.60 +short)"
echo "  Forward: $(dig @172.25.0.10 mail.lab.dns A +short)"
```

### Exercise 13.5: Using 'host' and 'nslookup' for Reverse Lookups
```bash
# 'host' command for reverse lookups
host 172.25.0.50 172.25.0.10

# 'nslookup' for reverse lookups
nslookup 172.25.0.50 172.25.0.10

# 'dig' with -x flag
dig @172.25.0.10 -x 172.25.0.50
```

### Exercise 13.6: Real-World Reverse DNS
```bash
# Check reverse DNS for Google's mail servers
dig google.com MX +short
# Pick an IP from google's mail servers and do PTR lookup

# Check reverse DNS for popular IPs
dig -x 8.8.8.8 +short      # Google DNS
dig -x 1.1.1.1 +short      # Cloudflare DNS
dig -x 208.67.222.222 +short  # OpenDNS
```

---

## 📝 Key Takeaways
- Reverse DNS maps IPs to hostnames using PTR records in `in-addr.arpa`
- **Email servers require PTR records** — no PTR = blocked/spam
- **FCrDNS**: PTR→hostname→A→IP must match the original IP
- Reverse DNS is controlled by the **IP owner** (ISP/hosting provider), not the domain owner
- `dig -x <IP>` is the quick way to do reverse lookups
