# Lab 01: Domain Fundamentals

## 🎯 Objective
Understand domain name structure, hierarchy, FQDN, and the domain lifecycle.

---

## 📖 Theory

### What is a Domain Name?
A **domain name** is a human-readable address used to identify resources on the Internet. Instead of remembering `172.217.14.206`, you type `google.com`.

### Domain Name Hierarchy
The DNS namespace is structured as an **inverted tree**:

```
                    . (Root)
                   / \
                 /     \
              com       org       in       net
             / \         |        |
          google  lab   wikipedia  irctc
           |      |
          www    www
```

| Level | Example | Description |
|-------|---------|-------------|
| **Root** | `.` | The invisible dot at the end of every domain |
| **TLD** | `.com`, `.org`, `.in` | Top-Level Domain - managed by registries |
| **ccTLD** | `.in`, `.uk`, `.jp` | Country Code TLD |
| **gTLD** | `.com`, `.net`, `.xyz` | Generic TLD |
| **Second-level** | `google` in `google.com` | Registered by organizations |
| **Subdomain** | `www`, `mail`, `blog` | Created by the domain owner |

### FQDN (Fully Qualified Domain Name)
An FQDN specifies the **exact position** in the DNS tree. It always ends with a dot (root):
```
www.google.com.
│   │      │  │
│   │      │  └── Root (.)
│   │      └───── TLD (.com)
│   └──────────── Second-level (google)
└──────────────── Subdomain (www)
```

### Domain vs Hostname
- **Domain**: `lab.dns` - represents a zone/namespace
- **Hostname**: `www.lab.dns` - a specific machine/service within the domain

### IDN (Internationalized Domain Names)
Domains using non-ASCII characters (e.g., `münchen.de`, `例え.jp`). They use **Punycode** encoding:
- `münchen.de` → `xn--mnchen-3ya.de`

### Domain Lifecycle
```
┌──────────────┐    ┌───────────┐    ┌──────────┐    ┌────────────┐
│ Registration │───▶│  Active   │───▶│ Expired  │───▶│ Redemption │
│   (New)      │    │ (1-10yr)  │    │ (30 days)│    │ (30 days)  │
└──────────────┘    └───────────┘    └──────────┘    └────────────┘
                         │                                  │
                         │ Renewal                          │
                         ▼                                  ▼
                    ┌───────────┐                    ┌────────────┐
                    │  Active   │                    │  Deleted   │
                    │ (Renewed) │                    │(Available) │
                    └───────────┘                    └────────────┘
```

---

## 🧪 Hands-On Exercises

### Exercise 1.1: Explore Domain Hierarchy
```bash
# Enter the lab client
docker exec -it dns-client bash -l

# Query the SOA (Start of Authority) to see domain info
dig @172.25.0.10 lab.dns SOA

# See the full hierarchy - notice the trailing dot (root)
dig @172.25.0.10 lab.dns NS +noall +answer

# Query a subdomain
dig @172.25.0.10 www.lab.dns A +noall +answer

# Query with the FQDN (explicit trailing dot)
dig @172.25.0.10 www.lab.dns. A +short
```

**Questions to answer:**
1. What happens if you omit the trailing dot in the zone file?
2. How many NS records does `lab.dns` have?
3. What is the serial number in the SOA record?

### Exercise 1.2: FQDN vs Relative Names
```bash
# This is an FQDN (ends with dot)
dig @172.25.0.10 www.lab.dns. A +short

# Compare with a relative name (no trailing dot - may have search domain appended)
dig @172.25.0.10 www.lab.dns A +short

# Check how the system resolves names
cat /etc/resolv.conf
```

### Exercise 1.3: Explore Real-World Domain Hierarchy
```bash
# Trace the full resolution path of a real domain
dig google.com +trace

# See TLD servers for .com
dig com. NS +short

# See root servers
dig . NS +short

# Check an IDN/Punycode domain
dig xn--n3h.com A +short  # This is ☁.com
```

### Exercise 1.4: Domain Structure Analysis
```bash
# Analyze the SOA record components
dig @172.25.0.10 lab.dns SOA +noall +answer

# Break down the output:
# lab.dns.  3600  IN  SOA  ns1.lab.dns. admin.lab.dns. (
#   2024032301  ; Serial - increment on each zone change
#   3600        ; Refresh - how often secondary checks primary
#   900         ; Retry - retry interval if refresh fails  
#   604800      ; Expire - when secondary stops serving zone
#   86400       ; Minimum TTL - negative caching duration
# )
```

---

## 📝 Key Takeaways
- DNS is hierarchical: Root → TLD → Second-level → Subdomain
- FQDN always ends with a dot (`.`) representing the root
- Domain ≠ Hostname: a domain is a zone, a hostname is a specific machine
- IDNs use Punycode to encode non-ASCII characters
- Domains have a lifecycle: Registration → Active → Expiry → Deletion
