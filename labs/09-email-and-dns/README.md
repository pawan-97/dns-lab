# Lab 09: Email & DNS (CRITICAL)

## 🎯 Objective
Master email-related DNS records — MX, SPF, DKIM, DMARC, PTR — and understand email deliverability.

---

## 📖 Theory

### Email DNS Records Overview
```
┌─────────────────────────────────────────────────────────────┐
│                Email DNS Record Stack                        │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  📨 MX    → Where to deliver email                          │
│  📋 SPF   → Who is ALLOWED to send email                    │
│  🔐 DKIM  → Cryptographic signature verification            │
│  🛡️ DMARC → Policy: what to do if SPF/DKIM fail            │
│  🔄 PTR   → Reverse DNS (IP → hostname validation)          │
│                                                              │
│  All 5 are needed for proper email deliverability!           │
└─────────────────────────────────────────────────────────────┘
```

### SPF (Sender Policy Framework)
Defines which IP addresses/servers are authorized to send email:
```
v=spf1 ip4:1.2.3.4 mx a:mail.example.com include:_spf.google.com -all
│      │            │  │                    │                        │
│      │            │  │                    │                        └─ Hard fail (reject)
│      │            │  │                    └─ Include Google's SPF
│      │            │  └─ Allow the A record IP
│      │            └─ Allow MX servers
│      └─ Allow this specific IP
└─ SPF version 1

Qualifiers: + (pass), - (hard fail), ~ (soft fail), ? (neutral)
```

### DKIM (DomainKeys Identified Mail)
Cryptographic signature added to email headers:
```
Sending server:
  1. Signs email body+headers with private key
  2. Adds DKIM-Signature header

Receiving server:
  1. Reads DKIM-Signature header
  2. Fetches public key from DNS (selector._domainkey.domain TXT)
  3. Verifies signature
```

### DMARC (Domain-based Message Authentication, Reporting, Conformance)
Policy for when SPF/DKIM checks fail:
```
v=DMARC1; p=reject; sp=quarantine; rua=mailto:reports@example.com
│         │         │               │
│         │         │               └─ Aggregate reports email
│         │         └─ Subdomain policy
│         └─ Policy: reject, quarantine, or none
└─ DMARC version

Policies:
  none      → monitor only (report but deliver)
  quarantine → send to spam
  reject    → drop the email
```

---

## 🧪 Hands-On Exercises

### Exercise 9.1: MX Records
```bash
docker exec -it dns-client bash -l

# Query MX records for lab.dns
dig @172.25.0.10 lab.dns MX +noall +answer
# 10 mail.lab.dns  (priority 10 - primary)
# 20 smtp.lab.dns  (priority 20 - backup)

# Query the dedicated email zone
dig @172.25.0.10 mail-lab.dns MX +noall +answer
# 10 mx1.mail-lab.dns   (primary)
# 20 mx2.mail-lab.dns   (secondary)
# 50 mx-backup.mail-lab.dns (backup)

# Verify MX targets resolve to A records
dig @172.25.0.10 mx1.mail-lab.dns A +short
dig @172.25.0.10 mx2.mail-lab.dns A +short

# Real-world: Check Google's MX records
dig google.com MX +short
```

### Exercise 9.2: SPF Records
```bash
# Check SPF record
dig @172.25.0.10 lab.dns TXT +short | grep spf
# "v=spf1 ip4:172.25.0.60 -all"

# Break it down:
# v=spf1         → SPF version 1
# ip4:172.25.0.60 → Allow this IP to send
# -all           → Hard fail everything else

# Check the email zone's SPF
dig @172.25.0.10 mail-lab.dns TXT +short | grep spf
# Includes mx, a, and specific IPs

# Real-world: Check Google's SPF
dig google.com TXT +short | grep spf
# They use include: to reference sub-policies
dig _spf.google.com TXT +short
```

### Exercise 9.3: DKIM Records
```bash
# DKIM records are at: selector._domainkey.domain
dig @172.25.0.10 dkim._domainkey.lab.dns TXT +short

# Email zone has multiple DKIM selectors
dig @172.25.0.10 default._domainkey.mail-lab.dns TXT +short
dig @172.25.0.10 google._domainkey.mail-lab.dns TXT +short

# Real-world: Check Google's DKIM
dig 20230601._domainkey.gmail.com TXT +short 2>/dev/null || \
    echo "Google rotates DKIM selectors frequently"

# DKIM record breakdown:
# v=DKIM1    → DKIM version
# k=rsa      → Key type (RSA)
# p=MIG...   → Public key (Base64 encoded)
```

### Exercise 9.4: DMARC Records
```bash
# DMARC is always at _dmarc.domain
dig @172.25.0.10 _dmarc.lab.dns TXT +short

# Detailed DMARC from email zone
dig @172.25.0.10 _dmarc.mail-lab.dns TXT +short
# v=DMARC1; p=reject; sp=quarantine; adkim=s; aspf=s; ...

# Breakdown:
# p=reject     → Reject emails that fail authentication
# sp=quarantine → Quarantine subdomain failures
# adkim=s      → DKIM strict alignment
# aspf=s       → SPF strict alignment
# rua=mailto:  → Aggregate reports
# ruf=mailto:  → Forensic reports
# fo=1         → Generate reports on any failure

# Real-world DMARC
dig _dmarc.google.com TXT +short
dig _dmarc.amazon.com TXT +short
```

### Exercise 9.5: Reverse DNS (PTR) for Email
```bash
# PTR records are CRITICAL for email deliverability
# Without proper PTR, your emails go to spam

dig @172.25.0.10 -x 172.25.0.60 +short
# Should return: mail.lab.dns.

# Email servers check: does PTR of sender IP match the EHLO hostname?
# Sender IP: 172.25.0.60
# PTR: mail.lab.dns
# EHLO: mail.lab.dns
# ✅ Match! Email is more trustworthy.

# Real-world: Check reverse DNS for Google's mail servers
dig google.com MX +short
# Get an IP and do reverse lookup
```

### Exercise 9.6: Email Autodiscover DNS Records
```bash
# SRV records for email client auto-configuration
dig @172.25.0.10 _autodiscover._tcp.mail-lab.dns SRV +noall +answer
dig @172.25.0.10 _submission._tcp.mail-lab.dns SRV +noall +answer
dig @172.25.0.10 _imap._tcp.mail-lab.dns SRV +noall +answer
dig @172.25.0.10 _imaps._tcp.mail-lab.dns SRV +noall +answer

# MTA-STS record
dig @172.25.0.10 _mta-sts.mail-lab.dns TXT +short

# TLS Reporting
dig @172.25.0.10 _smtp._tls.mail-lab.dns TXT +short
```

### Exercise 9.7: Complete Email DNS Audit
```bash
# Full email DNS validation checklist:
echo "=== MX Records ==="
dig @172.25.0.10 mail-lab.dns MX +short

echo ""
echo "=== SPF ==="
dig @172.25.0.10 mail-lab.dns TXT +short | grep spf

echo ""
echo "=== DKIM ==="
dig @172.25.0.10 default._domainkey.mail-lab.dns TXT +short

echo ""
echo "=== DMARC ==="
dig @172.25.0.10 _dmarc.mail-lab.dns TXT +short

echo ""
echo "=== PTR (Reverse DNS) ==="
dig @172.25.0.10 -x 172.25.0.60 +short

echo ""
echo "=== MTA-STS ==="
dig @172.25.0.10 _mta-sts.mail-lab.dns TXT +short

# Missing any of these = email deliverability problems!
```

---

## 📝 Key Takeaways
- **MX** routes email to mail servers (lower priority = preferred)
- **SPF** defines authorized senders (IP-based)
- **DKIM** provides cryptographic signature verification
- **DMARC** defines the policy for authentication failures
- **PTR** (reverse DNS) is required for email server reputation
- All 5 records are needed for proper email deliverability
- Missing SPF/DKIM/DMARC = emails likely land in spam
