# Lab 02: Domain Registration & Management

## 🎯 Objective
Understand how domains are registered, managed, and secured — including WHOIS, nameserver delegation, glue records, and transfer processes.

---

## 📖 Theory

### Domain Registrar Ecosystem
```
┌──────────────────────────────────────────────────────────────┐
│                        ICANN                                  │
│                 (Governing Body)                              │
└──────────────────────┬───────────────────────────────────────┘
                       │
        ┌──────────────┼──────────────┐
        ▼              ▼              ▼
   ┌─────────┐   ┌─────────┐   ┌─────────┐
   │Registry │   │Registry │   │Registry │
   │Verisign │   │PIR      │   │ Donuts  │
   │(.com)   │   │(.org)   │   │(.xyz)   │
   └────┬────┘   └────┬────┘   └────┬────┘
        │              │              │
   ┌────┴────┐   ┌────┴────┐   ┌────┴────┐
   │Registrar│   │Registrar│   │Registrar│
   │GoDaddy  │   │Namecheap│   │Cloudflr │
   └────┬────┘   └────┬────┘   └────┬────┘
        │              │              │
   ┌────┴────┐   ┌────┴────┐   ┌────┴────┐
   │End User │   │End User │   │End User │
   └─────────┘   └─────────┘   └─────────┘
```

### WHOIS Records
WHOIS provides registration info: registrant, registrar, nameservers, dates.

### Nameserver Delegation
When you register a domain, you point it to nameservers. The TLD registry stores this delegation:
```
.com TLD server knows:
  example.com → ns1.example.com, ns2.example.com
```

### Glue Records
**Problem**: If `example.com` uses `ns1.example.com` as its nameserver, there's a chicken-and-egg problem — you need to resolve `ns1.example.com` to find the nameserver for `example.com`.

**Solution**: **Glue records** — the parent zone (`.com`) stores the IP address alongside the NS delegation:
```
example.com.    IN  NS  ns1.example.com.
ns1.example.com. IN A   1.2.3.4         ← This is the glue record!
```

### Domain Locking
| Lock Type | Description |
|-----------|-------------|
| **clientTransferProhibited** | Prevents unauthorized transfer |
| **clientDeleteProhibited** | Prevents domain deletion |
| **clientUpdateProhibited** | Prevents DNS changes |
| **serverTransferProhibited** | Registry-level transfer lock |

### Domain Transfer Process (5-step)
```
1. Unlock domain at current registrar
2. Get EPP/Auth code from current registrar
3. Initiate transfer at new registrar with EPP code
4. Confirm transfer via email
5. Wait 5-7 days for completion
```

---

## 🧪 Hands-On Exercises

### Exercise 2.1: Explore WHOIS Data
```bash
docker exec -it dns-client bash -l

# Query WHOIS for real domains
whois google.com | head -50

# Look at key fields:
# - Registrar
# - Creation Date
# - Expiration Date
# - Name Servers
# - Status (domain locks)

# Compare different domains
whois github.com | grep -i "name server"
whois cloudflare.com | grep -i "status"
```

### Exercise 2.2: Understand Nameserver Delegation
```bash
# See how our lab zone delegates to nameservers
dig @172.25.0.10 lab.dns NS +noall +answer +additional

# The +additional section shows GLUE RECORDS
dig @172.25.0.10 lab.dns NS +noall +answer +additional

# See how real TLD servers delegate
dig com. NS +short
dig google.com NS +trace
```

### Exercise 2.3: Examine Glue Records
```bash
# Query the parent zone for NS records + glue
dig @172.25.0.10 lab.dns NS +noall +authority +additional

# Notice: the ADDITIONAL section contains A records for nameservers
# These are the glue records that break the circular dependency

# For real domains, you can see glue at the TLD level:
dig google.com NS +trace +additional
```

### Exercise 2.4: Domain Status Codes
```bash
# Check domain status (lock indicators)
whois google.com | grep -i status

# Common statuses you'll see:
# clientTransferProhibited - Can't transfer
# clientDeleteProhibited - Can't delete
# clientUpdateProhibited - Can't update
# serverTransferProhibited - Registry level lock

# Check nameserver delegation info
whois google.com | grep -i "name server"
```

### Exercise 2.5: Examine SOA Record for Zone Management
```bash
# The SOA record contains zone management parameters
dig @172.25.0.10 lab.dns SOA +multiline

# Output breakdown:
# MNAME  = primary nameserver
# RNAME  = admin email (@ replaced with .)
# SERIAL = version number (YYYYMMDDNN)
# REFRESH = how often secondary checks primary
# RETRY   = retry interval on failure
# EXPIRE  = time until secondary stops serving
# MINIMUM = negative caching TTL
```

---

## 📝 Key Takeaways
- ICANN → Registries → Registrars → End Users (the registration hierarchy)
- WHOIS reveals registrant, registrar, nameservers, and domain status
- Glue records solve the chicken-and-egg problem for in-zone nameservers
- Domain locks (client/server level) prevent unauthorized changes
- SOA record contains critical zone management parameters
