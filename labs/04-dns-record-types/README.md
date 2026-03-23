# Lab 04: DNS Record Types (VERY IMPORTANT)

## 🎯 Objective
Master every DNS record type — from the essential A/AAAA/CNAME/MX/TXT to advanced SRV/PTR/SOA/CAA/NAPTR/DNAME/LOC.

---

## 📖 Theory

### Record Type Quick Reference

| Record | Purpose | Example |
|--------|---------|---------|
| **A** | Maps name → IPv4 | `www → 1.2.3.4` |
| **AAAA** | Maps name → IPv6 | `www → 2001:db8::1` |
| **CNAME** | Alias/Canonical name | `blog → www.example.com` |
| **NS** | Nameserver delegation | `example.com → ns1.dns.com` |
| **MX** | Mail delivery routing | `example.com → mail.example.com` |
| **TXT** | Arbitrary text data | SPF, DKIM, verification tokens |
| **SRV** | Service location (port+host) | `_http._tcp → port 80 on www` |
| **PTR** | Reverse DNS (IP → name) | `1.2.3.4 → www.example.com` |
| **SOA** | Zone authority info | Serial, refresh, retry, expire |
| **CAA** | Certificate authority limits | Only `letsencrypt.org` can issue |
| **NAPTR** | URI rewriting rules | Used in ENUM, SIP |
| **LOC** | Geographic location | Latitude/Longitude/Altitude |

### Important Rules
1. **CNAME cannot coexist** with any other record at the same name (except RRSIG)
2. **Zone apex** (`@`) cannot have a CNAME — use ALIAS/ANAME if your provider supports it
3. **MX must point to an A/AAAA record**, never a CNAME
4. **NS records** use FQDNs (with trailing dot)

---

## 🧪 Hands-On Exercises

### Exercise 4.1: A Records (IPv4)
```bash
docker exec -it dns-client bash -l

# Query A records
dig @172.25.0.10 www.lab.dns A +noall +answer
dig @172.25.0.10 ns1.lab.dns A +noall +answer
dig @172.25.0.10 mail.lab.dns A +noall +answer

# Round-robin A records (multiple IPs for same name)
dig @172.25.0.10 app.lab.dns A +noall +answer
# Notice: TWO A records returned! (172.25.0.50 and 172.25.0.51)
# This is basic DNS load balancing

# Query multiple times - order may change (round-robin)
for i in $(seq 1 5); do
    echo "Query $i:"
    dig @172.25.0.10 app.lab.dns A +short
    echo "---"
done
```

### Exercise 4.2: AAAA Records (IPv6)
```bash
# IPv6 address records
dig @172.25.0.10 www.lab.dns AAAA +noall +answer
dig @172.25.0.10 ipv6only.lab.dns AAAA +noall +answer

# Dual-stack: query both A and AAAA
dig @172.25.0.10 www.lab.dns A +short
dig @172.25.0.10 www.lab.dns AAAA +short
# www.lab.dns has BOTH IPv4 and IPv6 (dual-stack)
```

### Exercise 4.3: CNAME Records (Aliases)
```bash
# CNAME records are aliases
dig @172.25.0.10 web.lab.dns CNAME +noall +answer
dig @172.25.0.10 blog.lab.dns CNAME +noall +answer
dig @172.25.0.10 cdn.lab.dns CNAME +noall +answer

# CNAME chain resolution - dig follows the chain
dig @172.25.0.10 web.lab.dns A +noall +answer
# Returns: web.lab.dns → CNAME → www.lab.dns → A → 172.25.0.50

# Important: CNAME at zone apex is NOT allowed
# That's why you can't do: lab.dns CNAME something.else
```

### Exercise 4.4: NS Records (Nameservers)
```bash
# Query nameserver records
dig @172.25.0.10 lab.dns NS +noall +answer

# See glue records in ADDITIONAL section
dig @172.25.0.10 lab.dns NS +additional

# Compare authoritative NS vs cached NS
dig @172.25.0.10 lab.dns NS +noall +answer  # Authoritative
dig @172.25.0.20 lab.dns NS +noall +answer  # Via resolver
```

### Exercise 4.5: MX Records (Mail Exchange)
```bash
# Query MX records - notice the PRIORITY numbers
dig @172.25.0.10 lab.dns MX +noall +answer
# 10 mail.lab.dns  (priority 10 = preferred)
# 20 smtp.lab.dns  (priority 20 = backup)

# Email lab zone has more MX records
dig @172.25.0.10 mail-lab.dns MX +noall +answer
# 10 mx1.mail-lab.dns   (primary)
# 20 mx2.mail-lab.dns   (secondary)
# 50 mx-backup.mail-lab.dns (backup)

# Lower number = higher priority!
```

### Exercise 4.6: TXT Records
```bash
# TXT records store arbitrary text
dig @172.25.0.10 lab.dns TXT +noall +answer

# SPF record (email sender policy)
dig @172.25.0.10 lab.dns TXT +short | grep spf

# DKIM record
dig @172.25.0.10 dkim._domainkey.lab.dns TXT +short

# DMARC record
dig @172.25.0.10 _dmarc.lab.dns TXT +short

# Google site verification token
dig @172.25.0.10 lab.dns TXT +short | grep google
```

### Exercise 4.7: SRV Records (Service Location)
```bash
# SRV format: _service._protocol.name TTL IN SRV priority weight port target
dig @172.25.0.10 _http._tcp.lab.dns SRV +noall +answer
dig @172.25.0.10 _https._tcp.lab.dns SRV +noall +answer
dig @172.25.0.10 _sip._tcp.lab.dns SRV +noall +answer
dig @172.25.0.10 _ldap._tcp.lab.dns SRV +noall +answer

# SRV fields explanation:
# Priority: lower = preferred
# Weight: load distribution among same-priority targets
# Port: TCP/UDP port of the service
# Target: hostname providing the service

# Kubernetes-style SRV
dig @172.25.0.10 _kubernetes._tcp.lab.dns SRV +noall +answer
```

### Exercise 4.8: PTR Records (Reverse DNS)
```bash
# Reverse lookup: IP → hostname
dig @172.25.0.10 -x 172.25.0.50 +noall +answer
dig @172.25.0.10 -x 172.25.0.10 +noall +answer
dig @172.25.0.10 -x 172.25.0.60 +noall +answer

# Manual reverse notation
# 172.25.0.50 → 50.0.25.172.in-addr.arpa
dig @172.25.0.10 50.0.25.172.in-addr.arpa PTR +noall +answer
```

### Exercise 4.9: SOA Record (Start of Authority)
```bash
# SOA contains zone metadata
dig @172.25.0.10 lab.dns SOA +noall +answer

# Multiline format (easier to read)
dig @172.25.0.10 lab.dns SOA +multiline

# Fields: MNAME RNAME SERIAL REFRESH RETRY EXPIRE MINIMUM
# MNAME   = Primary nameserver
# RNAME   = Admin email (admin.lab.dns = admin@lab.dns)
# SERIAL  = Zone version (increment on changes)
# REFRESH = Secondary check interval
# RETRY   = Retry after failed refresh
# EXPIRE  = When secondary stops serving stale data
# MINIMUM = Negative caching TTL
```

### Exercise 4.10: CAA Records (Certificate Authority Authorization)
```bash
# CAA restricts which CAs can issue certificates
dig @172.25.0.10 lab.dns CAA +noall +answer

# Fields: flag tag value
# flag=0, tag=issue → who can issue regular certs
# flag=0, tag=issuewild → who can issue wildcard certs
# flag=0, tag=iodef → where to report violations

# Only letsencrypt.org can issue certs for lab.dns!
```

### Exercise 4.11: LOC Records (Location)
```bash
# Geographic location record
dig @172.25.0.10 lab.dns LOC +noall +answer
# Shows latitude, longitude, altitude
```

### Exercise 4.12: NAPTR Records (Naming Authority Pointer)
```bash
# NAPTR is used for URI rewrites (SIP, ENUM)
dig @172.25.0.10 lab.dns NAPTR +noall +answer

# Fields: Order Preference "Flags" "Service" "Regexp" Replacement
# Used to convert one identifier to another (e.g., phone number → SIP URI)
```

### Exercise 4.13: Wildcard Records
```bash
# Wildcard: any subdomain of wild.lab.dns resolves
dig @172.25.0.10 anything.wild.lab.dns A +short
dig @172.25.0.10 test123.wild.lab.dns A +short
dig @172.25.0.10 hello.world.wild.lab.dns A +short
# All resolve to 172.25.0.50!
```

### Exercise 4.14: Query ALL Record Types
```bash
# Query all records for a name (ANY query)
dig @172.25.0.10 lab.dns ANY

# Note: Many public DNS servers now refuse ANY queries (RFC 8482)
# But authoritative servers still support them

# Use +multiline for readable SOA
dig @172.25.0.10 lab.dns ANY +multiline
```

---

## 📝 Key Takeaways
- **A/AAAA**: Fundamental name → IP mapping
- **CNAME**: Aliases (cannot coexist with other records at same name)
- **MX**: Mail routing with priority (lower = preferred)
- **TXT**: Versatile — used for SPF, DKIM, DMARC, site verification
- **SRV**: Service discovery with priority, weight, port, and target
- **PTR**: Reverse DNS — critical for email deliverability
- **SOA**: Zone authority and management parameters
- **CAA**: Security control for SSL certificate issuance
