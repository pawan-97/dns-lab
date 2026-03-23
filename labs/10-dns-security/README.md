# Lab 10: DNS Security

## 🎯 Objective
Understand DNS threats (spoofing, cache poisoning) and defenses (DNSSEC, DoH, DoT, CAA).

---

## 📖 Theory

### DNS Security Threats
```
┌──────────────────────────────────────────────────────────────┐
│                   DNS Attack Vectors                          │
├──────────────────────────────────────────────────────────────┤
│                                                               │
│  🎭 DNS Spoofing                                              │
│     Attacker sends forged DNS responses                       │
│     Client thinks attacker's IP is the real server            │
│                                                               │
│  💉 Cache Poisoning (Kaminsky Attack)                         │
│     Inject false records into resolver cache                  │
│     All users of that resolver get bad data                   │
│                                                               │
│  📡 DNS Amplification (DDoS)                                  │
│     Small query → large response                              │
│     Spoofed source IP → reflection attack                     │
│                                                               │
│  🕵️ DNS Hijacking                                             │
│     Redirect queries at ISP/router level                      │
│     Man-in-the-middle the DNS path                            │
│                                                               │
│  📊 DNS Tunneling                                             │
│     Exfiltrate data encoded in DNS queries                    │
│     C2 communication via DNS TXT records                      │
│                                                               │
└──────────────────────────────────────────────────────────────┘
```

### DNSSEC
DNSSEC adds cryptographic signatures to DNS records:
```
┌──────────────────────────────────────────────────────────────┐
│                    DNSSEC Chain of Trust                      │
├──────────────────────────────────────────────────────────────┤
│                                                               │
│  Root (.)                                                     │
│     │ DNSKEY + DS record                                      │
│     ▼                                                         │
│  TLD (.com)                                                   │
│     │ DNSKEY + DS record                                      │
│     ▼                                                         │
│  Authoritative (example.com)                                  │
│     │ DNSKEY + RRSIG (signature over each record set)         │
│     ▼                                                         │
│  Resolver validates signatures up the chain                   │
│                                                               │
│  Key records:                                                 │
│  DNSKEY  = Public key for the zone                            │
│  RRSIG   = Signature over a record set                        │
│  DS      = Hash of child's DNSKEY (delegation of trust)       │
│  NSEC/3  = Proof that a name doesn't exist                    │
│                                                               │
└──────────────────────────────────────────────────────────────┘
```

### DoH & DoT
| | DNS over HTTPS (DoH) | DNS over TLS (DoT) |
|---|---|---|
| **Port** | 443 | 853 |
| **Protocol** | HTTPS | TLS |
| **Encryption** | ✅ | ✅ |
| **Blocked by** | Harder (looks like HTTPS) | Easier (unique port) |
| **Used by** | Firefox, Chrome | Android, systemd-resolved |

---

## 🧪 Hands-On Exercises

### Exercise 10.1: CAA Records
```bash
docker exec -it dns-client bash -l

# CAA restricts which CAs can issue SSL certs
dig @172.25.0.10 lab.dns CAA +noall +answer

# Only letsencrypt.org is allowed!
# flag=0, tag=issue → regular certs
# flag=0, tag=issuewild → wildcard certs
# flag=0, tag=iodef → violation reporting

# Real-world CAA
dig google.com CAA +short
dig cloudflare.com CAA +short
```

### Exercise 10.2: DNSSEC Validation
```bash
# Check if a real domain has DNSSEC
dig cloudflare.com A +dnssec +short

# Query with DNSSEC flags
dig cloudflare.com A +dnssec +multiline +noall +answer

# The RRSIG record is the cryptographic signature
# Check DNSKEY
dig cloudflare.com DNSKEY +short

# Check DS record (delegation signer at parent)
dig cloudflare.com DS +short

# Trace DNSSEC chain of trust
dig cloudflare.com A +trace +dnssec 2>/dev/null | head -50

# Verify with +sigchase (if available)
dig cloudflare.com A +dnssec +cd  # +cd = checking disabled
dig cloudflare.com A +dnssec      # Standard DNSSEC validation
```

### Exercise 10.3: DNSSEC Failure Detection
```bash
# Test a deliberately DNSSEC-broken domain
dig dnssec-failed.org A +dnssec

# Compare with valid DNSSEC
dig cloudflare.com A +dnssec

# Check the AD (Authenticated Data) flag
dig cloudflare.com A +dnssec +comments | grep flags
# AD flag present = DNSSEC validated

# Without DNSSEC
dig lab.dns A +comments | grep flags
# No AD flag = not DNSSEC signed
```

### Exercise 10.4: DNS over HTTPS (DoH)
```bash
# Query Google's DoH endpoint
curl -s "https://dns.google/resolve?name=www.google.com&type=A" | jq .

# Query Cloudflare's DoH endpoint
curl -s "https://cloudflare-dns.com/dns-query?name=www.google.com&type=A" \
  -H "Accept: application/dns-json" | jq .

# Compare response fields
curl -s "https://dns.google/resolve?name=lab.dns&type=A" | jq .Status
# Status 0 = NOERROR, 3 = NXDOMAIN
```

### Exercise 10.5: DNS over TLS (DoT)
```bash
# Test DNS over TLS to Cloudflare (port 853)
# Using openssl to establish TLS connection
echo "" | timeout 5 openssl s_client -connect 1.1.1.1:853 2>/dev/null | head -20

# Using drill/kdig if available
# kdig @1.1.1.1 +tls www.google.com A
```

### Exercise 10.6: DNS Version Hiding
```bash
# BIND version query (security info leakage)
dig @172.25.0.10 version.bind TXT CH +short
# We configured: "DNS Lab - Not telling you!"

# Real servers should hide their version
# This prevents attackers from finding exploits
```

### Exercise 10.7: DNS Amplification Attack Awareness
```bash
# DNS amplification: small query → large response
# ANY queries can return large responses

# Measure response sizes
dig @172.25.0.10 lab.dns ANY +stats 2>&1 | grep "MSG SIZE"
# Compare with simple query
dig @172.25.0.10 www.lab.dns A +stats 2>&1 | grep "MSG SIZE"

# Amplification factor = response size / query size
# This is why rate limiting and BCP38 are important
```

### Exercise 10.8: Rate Limiting in BIND
```bash
# Our BIND config has rate limiting:
# rate-limit { responses-per-second 10; };

# Generate rapid queries (observe rate limiting)
for i in $(seq 1 50); do
    dig @172.25.0.10 www.lab.dns A +short &
done
wait

# Some queries may be rate-limited (SLIP responses)
```

---

## 📝 Key Takeaways
- **DNS spoofing/cache poisoning**: Major threats to DNS integrity
- **DNSSEC**: Cryptographic chain of trust (DNSKEY → RRSIG → DS)
- **DoH/DoT**: Encrypt DNS queries in transit (privacy)
- **CAA**: Controls which CAs can issue certs for your domain
- **Rate limiting**: Mitigates DNS amplification DDoS
- Hide BIND version to reduce attack surface
