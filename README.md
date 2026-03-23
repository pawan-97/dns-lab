# 🌐 DNS Learning Lab

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

A comprehensive, hands-on DNS learning environment built with Docker containers. Covers everything from domain fundamentals to real-world SRE troubleshooting scenarios.

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         DNS Lab Architecture                             │
│                                                                          │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐                   │
│  │ BIND Primary │  │BIND Secondary│  │   Unbound    │                   │
│  │  (ns1)       │  │  (ns2)       │  │  (resolver)  │                   │
│  │ 172.25.0.10  │  │ 172.25.0.11  │  │ 172.25.0.20  │                   │
│  │ Port: 5553   │  │ Port: 5554   │  │ Port: 5555   │                   │
│  └──────┬───────┘  └──────┬───────┘  └──────────────┘                   │
│         │  Zone Transfer   │                                             │
│         └──────────────────┘                                             │
│                                                                          │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐                   │
│  │   CoreDNS    │  │  Web Server  │  │ Web Server 2 │                   │
│  │ (K8s-style)  │  │   (nginx)    │  │   (nginx)    │                   │
│  │ 172.25.0.30  │  │ 172.25.0.50  │  │ 172.25.0.51  │                   │
│  │ Port: 5556   │  └──────────────┘  └──────────────┘                   │
│  │ Metrics:9153 │                                                        │
│  └──────────────┘  ┌──────────────┐  ┌──────────────┐                   │
│                    │  Mail Server │  │  DNS Monitor  │                   │
│  ┌──────────────┐  │   (mock)     │  │  (health)    │                   │
│  │  DNS Client  │  │ 172.25.0.60  │  │ 172.25.0.70  │                   │
│  │  (tools)     │  └──────────────┘  └──────────────┘                   │
│  │ 172.25.0.100 │                                                        │
│  └──────────────┘                                                        │
│                                                                          │
│  Networks: dns-public (172.25.0.0/24) │ dns-internal (172.26.0.0/24)    │
└─────────────────────────────────────────────────────────────────────────┘
```

## 📦 Containers

| Container | IP | Port (Host) | Purpose |
|-----------|-----|-------------|---------|
| `bind-primary` | 172.25.0.10 | 5553 | Authoritative DNS (primary) |
| `bind-secondary` | 172.25.0.11 | 5554 | Authoritative DNS (secondary) |
| `unbound-resolver` | 172.25.0.20 | 5555 | Recursive resolver |
| `coredns` | 172.25.0.30 | 5556, 9153 | Kubernetes-style DNS |
| `dns-client` | 172.25.0.100 | — | Interactive shell with tools |
| `webserver` | 172.25.0.50 | — | Web server for A/CNAME labs |
| `webserver2` | 172.25.0.51 | — | Second web server (load balancing) |
| `mailserver` | 172.25.0.60 | — | Mock SMTP server |
| `dns-monitor` | 172.25.0.70 | — | Health checker |

## 🚀 Quick Start

### 1. Start the Lab
```bash
chmod +x scripts/*.sh
bash scripts/start-lab.sh
```

Or manually:
```bash
docker compose up -d --build
```

### 2. Enter the Lab Shell
```bash
docker exec -it dns-client bash -l
```

### 3. Run Your First DNS Query
```bash
# Inside the dns-client container:
dig @172.25.0.10 www.lab.dns A +short
# Output: 172.25.0.50
```

### 4. Query from Host Machine
```bash
# You can also query from your Mac directly:
dig @localhost -p 5553 www.lab.dns A +short
```

### 5. Validate Everything Works
```bash
docker exec -it dns-client bash /scripts/validate-lab.sh
```

### 6. Stop the Lab
```bash
bash scripts/stop-lab.sh
```

---

## 📚 Lab Modules (20 Total)

| # | Module | Difficulty | Topics |
|---|--------|-----------|--------|
| 01 | [Domain Fundamentals](labs/01-domain-fundamentals/) | ⭐ | Hierarchy, FQDN, IDN, lifecycle |
| 02 | [Domain Registration](labs/02-domain-registration/) | ⭐ | WHOIS, registrars, glue records |
| 03 | [DNS Basics](labs/03-dns-basics/) | ⭐⭐ | Recursive vs iterative, query flow |
| 04 | [DNS Record Types](labs/04-dns-record-types/) | ⭐⭐ | A, AAAA, CNAME, MX, TXT, SRV, PTR, SOA, CAA |
| 05 | [Resolution Internals](labs/05-dns-resolution-internals/) | ⭐⭐ | Stub resolver, root servers, negative caching |
| 06 | [Caching & Performance](labs/06-dns-caching-performance/) | ⭐⭐ | TTL tuning, cache poisoning, CDN caching |
| 07 | [Authoritative Providers](labs/07-authoritative-dns-providers/) | ⭐⭐ | BIND, CoreDNS, managed DNS |
| 08 | [DNS in Kubernetes](labs/08-dns-in-kubernetes/) | ⭐⭐⭐ | CoreDNS, service discovery, headless svc |
| 09 | [Email & DNS](labs/09-email-and-dns/) | ⭐⭐⭐ | MX, SPF, DKIM, DMARC, PTR |
| 10 | [DNS Security](labs/10-dns-security/) | ⭐⭐⭐ | DNSSEC, DoH/DoT, spoofing, CAA |
| 11 | [Load Balancing](labs/11-dns-load-balancing/) | ⭐⭐ | Round-robin, GeoDNS, failover |
| 12 | [CDN Integration](labs/12-cdn-dns-integration/) | ⭐⭐ | Anycast, edge caching, CNAME flattening |
| 13 | [Reverse DNS](labs/13-reverse-dns/) | ⭐⭐ | PTR, in-addr.arpa, FCrDNS |
| 14 | [Troubleshooting](labs/14-dns-troubleshooting/) | ⭐⭐⭐ | dig/nslookup/host, NXDOMAIN, SERVFAIL |
| 15 | [DNS Propagation](labs/15-dns-propagation/) | ⭐⭐ | Cache expiry, TTL strategy |
| 16 | [Split Horizon](labs/16-split-horizon-private-dns/) | ⭐⭐⭐ | Internal/external DNS, VPC DNS |
| 17 | [Advanced Concepts](labs/17-advanced-dns-concepts/) | ⭐⭐⭐ | AXFR/IXFR, EDNS, rate limiting |
| 18 | [Automation & IaC](labs/18-dns-automation-iac/) | ⭐⭐⭐ | Terraform, GitOps, dynamic DNS |
| 19 | [Monitoring](labs/19-monitoring-observability/) | ⭐⭐⭐ | Metrics, logs, alerting |
| 20 | [SRE Scenarios](labs/20-real-world-sre-scenarios/) | ⭐⭐⭐⭐ | Real-world incidents, playbooks |

---

## 🗺️ DNS Zones Available

| Zone | Type | Description |
|------|------|-------------|
| `lab.dns` | Forward | Main zone with ALL record types |
| `0.25.172.in-addr.arpa` | Reverse | PTR records for reverse DNS |
| `internal.lab.dns` | Internal | Split-horizon / private DNS |
| `secure.lab.dns` | DNSSEC | For DNSSEC exercises |
| `mail-lab.dns` | Email | Email DNS (MX, SPF, DKIM, DMARC) |
| `cluster.local` | K8s | Kubernetes-style service discovery |

---

## 🔧 Tools Available (in dns-client)

| Tool | Usage |
|------|-------|
| `dig` | DNS lookup and debug (`dig @server domain TYPE`) |
| `nslookup` | Interactive DNS lookup |
| `host` | Simple DNS lookup |
| `drill` | DNSSEC-aware DNS lookup |
| `whois` | Domain registration info |
| `curl` | HTTP requests (verify DNS resolution) |
| `tcpdump` | Packet capture |
| `nmap` | Network scanning |
| `openssl` | TLS/SSL testing |

---

## 📂 Project Structure

```
dns-lab/
├── docker-compose.yml          # Container orchestration
├── README.md                   # This file
├── config/
│   ├── bind-primary/           # BIND9 primary server config
│   │   ├── named.conf
│   │   ├── named.conf.options
│   │   ├── named.conf.local
│   │   └── zones/
│   │       ├── db.lab.dns          # Main forward zone
│   │       ├── db.172.25.0         # Reverse zone
│   │       ├── db.internal.lab.dns # Internal zone
│   │       ├── db.secure.lab.dns   # DNSSEC zone
│   │       └── db.mail-lab.dns     # Email zone
│   ├── bind-secondary/         # BIND9 secondary server
│   ├── unbound/                # Recursive resolver
│   ├── coredns/                # Kubernetes-style DNS
│   │   ├── Corefile
│   │   └── zones/
│   │       └── db.cluster.local
│   ├── dns-client/             # Client container
│   ├── webserver/              # Web server 1
│   ├── webserver2/             # Web server 2
│   ├── mailserver/             # Mock SMTP
│   └── dns-monitor/            # Health monitor
├── scripts/
│   ├── start-lab.sh            # Start everything
│   ├── stop-lab.sh             # Stop everything
│   └── validate-lab.sh         # Test all records
└── labs/
    ├── 01-domain-fundamentals/
    ├── 02-domain-registration/
    ├── ...
    └── 20-real-world-sre-scenarios/
```

---

## 🎓 Recommended Learning Path

### Week 1: Foundations
1. Lab 01: Domain Fundamentals
2. Lab 02: Domain Registration
3. Lab 03: DNS Basics
4. Lab 04: DNS Record Types ⭐

### Week 2: How DNS Works
5. Lab 05: Resolution Internals
6. Lab 06: Caching & Performance
7. Lab 07: Authoritative Providers
8. Lab 13: Reverse DNS

### Week 3: Critical Topics
9. Lab 08: DNS in Kubernetes ⭐⭐
10. Lab 09: Email & DNS ⭐⭐
11. Lab 10: DNS Security
12. Lab 11: Load Balancing

### Week 4: Production & SRE
13. Lab 12: CDN Integration
14. Lab 14: Troubleshooting ⭐⭐
15. Lab 15: Propagation
16. Lab 16: Split Horizon

### Week 5: Advanced
17. Lab 17: Advanced Concepts
18. Lab 18: Automation & IaC
19. Lab 19: Monitoring
20. Lab 20: SRE Scenarios ⭐⭐⭐

---

## 📋 Prerequisites

- Docker & Docker Compose
- `dig` command on host (optional - can use from inside container)
- Basic networking knowledge

---

## 🆘 Common Issues

**Container won't start?**
```bash
docker compose logs bind-primary
```

**DNS query timeout?**
```bash
# Check if container is running
docker ps | grep bind-primary

# Check network connectivity
docker exec dns-client ping -c 1 172.25.0.10
```

**Port conflict?**
```bash
# Change host ports in docker-compose.yml if 5553-5556 are in use
```

---

## 📄 License

This project is licensed under the **MIT License** — free to use, modify, distribute, and share for any purpose, including commercial use. See the [LICENSE](LICENSE) file for full details.

---

**Happy Learning! 🚀**
