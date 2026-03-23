# Lab 18: DNS Automation & IaC

## 🎯 Objective
Learn DNS automation with Terraform, dynamic DNS updates, API-driven DNS, and GitOps patterns.

---

## 📖 Theory

### DNS as Code
```
┌─────────────────────────────────────────────────────────┐
│                DNS Automation Stack                       │
├─────────────────────────────────────────────────────────┤
│                                                           │
│  ┌─────────┐   ┌─────────┐   ┌─────────┐                │
│  │Terraform │   │Ansible  │   │ API     │                │
│  │(IaC)     │   │(Config) │   │(Direct) │                │
│  └────┬─────┘   └────┬────┘   └────┬────┘                │
│       │               │             │                     │
│       └───────────────┤─────────────┘                     │
│                       ▼                                   │
│  ┌────────────────────────────────────┐                   │
│  │   DNS Provider API                 │                   │
│  │   (Route53 / Cloudflare / BIND)    │                   │
│  └────────────────────────────────────┘                   │
│                                                           │
│  GitOps:  Git repo → CI/CD → DNS changes                 │
│  Dynamic: Application → API → DNS update                  │
│  Manual:  Admin → nsupdate → BIND                        │
│                                                           │
└─────────────────────────────────────────────────────────┘
```

### Terraform DNS Examples

#### AWS Route 53
```hcl
resource "aws_route53_zone" "main" {
  name = "example.com"
}

resource "aws_route53_record" "www" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "www.example.com"
  type    = "A"
  ttl     = 300
  records = ["1.2.3.4"]
}

# Alias record (CNAME at apex)
resource "aws_route53_record" "apex" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "example.com"
  type    = "A"
  alias {
    name                   = aws_lb.main.dns_name
    zone_id                = aws_lb.main.zone_id
    evaluate_target_health = true
  }
}
```

#### Cloudflare
```hcl
resource "cloudflare_record" "www" {
  zone_id = var.zone_id
  name    = "www"
  content = "1.2.3.4"
  type    = "A"
  ttl     = 300
  proxied = true  # Orange cloud!
}
```

### Dynamic DNS (DDNS)
```bash
# nsupdate (BIND built-in dynamic update)
nsupdate << EOF
server 172.25.0.10
zone lab.dns
update add dynamic.lab.dns 300 A 172.25.0.99
send
EOF
```

---

## 🧪 Hands-On Exercises

### Exercise 18.1: Terraform DNS Configuration (Dry Run)
```bash
docker exec -it dns-client bash -l

# Create a sample Terraform configuration for DNS
cat << 'EOF'
# ─── terraform/route53.tf ───

# AWS Route53 Zone
resource "aws_route53_zone" "lab" {
  name    = "lab.dns"
  comment = "DNS Lab Zone"

  tags = {
    Environment = "lab"
    ManagedBy   = "terraform"
  }
}

# A Record
resource "aws_route53_record" "www" {
  zone_id = aws_route53_zone.lab.zone_id
  name    = "www.lab.dns"
  type    = "A"
  ttl     = 300
  records = ["172.25.0.50"]
}

# MX Records
resource "aws_route53_record" "mx" {
  zone_id = aws_route53_zone.lab.zone_id
  name    = "lab.dns"
  type    = "MX"
  ttl     = 3600
  records = [
    "10 mail.lab.dns",
    "20 smtp.lab.dns",
  ]
}

# SPF Record
resource "aws_route53_record" "spf" {
  zone_id = aws_route53_zone.lab.zone_id
  name    = "lab.dns"
  type    = "TXT"
  ttl     = 3600
  records = ["v=spf1 ip4:172.25.0.60 -all"]
}

# CNAME Record
resource "aws_route53_record" "blog" {
  zone_id = aws_route53_zone.lab.zone_id
  name    = "blog.lab.dns"
  type    = "CNAME"
  ttl     = 300
  records = ["www.lab.dns"]
}

# Health Check + Failover
resource "aws_route53_health_check" "www" {
  fqdn              = "www.lab.dns"
  port               = 80
  type               = "HTTP"
  resource_path      = "/health"
  failure_threshold  = 3
  request_interval   = 30
}
EOF

echo ""
echo "This is what DNS-as-Code looks like with Terraform!"
```

### Exercise 18.2: Cloudflare Terraform Example
```bash
cat << 'EOF'
# ─── terraform/cloudflare.tf ───

resource "cloudflare_record" "www" {
  zone_id = var.zone_id
  name    = "www"
  content = "172.25.0.50"
  type    = "A"
  ttl     = 300
  proxied = true   # Orange cloud = CDN/DDoS protection
}

resource "cloudflare_record" "api" {
  zone_id = var.zone_id
  name    = "api"
  content = "172.25.0.50"
  type    = "A"
  ttl     = 1      # Auto TTL when proxied
  proxied = true
}

# Proxied = false → DNS only (gray cloud)
resource "cloudflare_record" "mail" {
  zone_id = var.zone_id
  name    = "mail"
  content = "172.25.0.60"
  type    = "A"
  ttl     = 3600
  proxied = false  # MX targets must NOT be proxied
}
EOF
```

### Exercise 18.3: Dynamic DNS Update Simulation
```bash
# Simulate dynamic DNS update pattern
echo "=== Current record ==="
dig @172.25.0.10 www.lab.dns A +short

echo ""
echo "=== Simulating dynamic update ==="
echo "In production, this would use nsupdate:"
echo '  nsupdate << EOF'
echo '  server 172.25.0.10'
echo '  zone lab.dns'  
echo '  update delete dynamic.lab.dns A'
echo '  update add dynamic.lab.dns 300 A 172.25.0.99'
echo '  send'
echo '  EOF'

echo ""
echo "Or via API (Cloudflare example):"
echo '  curl -X PUT "https://api.cloudflare.com/client/v4/zones/{zone}/dns_records/{id}" \'
echo '    -H "Authorization: Bearer {token}" \'
echo '    -H "Content-Type: application/json" \'
echo '    --data "{\"type\":\"A\",\"name\":\"dynamic\",\"content\":\"1.2.3.4\",\"ttl\":300}"'
```

### Exercise 18.4: GitOps DNS Pattern
```bash
cat << 'EOF'
# ─── GitOps DNS Workflow ───

# 1. DNS records defined in Git
# dns-records/
# ├── production/
# │   ├── lab.dns.yaml
# │   └── mail-lab.dns.yaml
# └── staging/
#     └── staging.lab.dns.yaml

# 2. Example YAML format (OctoDNS style)
# lab.dns.yaml:
---
www:
  type: A
  values:
    - 172.25.0.50
  ttl: 300

mail:
  type: MX
  values:
    - priority: 10
      value: mail.lab.dns.
  ttl: 3600

'':  # Zone apex
  type: TXT
  values:
    - "v=spf1 ip4:172.25.0.60 -all"

# 3. CI/CD pipeline applies changes
# push → PR review → merge → terraform apply / octodns-sync
EOF
```

### Exercise 18.5: Verify DNS Records Match IaC
```bash
# Audit: do DNS records match what we expect?
echo "╔════════════════════════════════════════╗"
echo "║  DNS Record Audit vs IaC Definition    ║"
echo "╚════════════════════════════════════════╝"

verify() {
    local name=$1 type=$2 expected=$3
    actual=$(dig @172.25.0.10 $name $type +short | head -1)
    if echo "$actual" | grep -q "$expected"; then
        echo "  ✅ $name $type = $actual"
    else
        echo "  ❌ $name $type = $actual (expected: $expected)"
    fi
}

verify "www.lab.dns" "A" "172.25.0.50"
verify "mail.lab.dns" "A" "172.25.0.60"
verify "ns1.lab.dns" "A" "172.25.0.10"
verify "web.lab.dns" "CNAME" "www.lab.dns"
```

---

## 📝 Key Takeaways
- **Terraform** is the standard for DNS-as-Code (Route53, Cloudflare)
- **GitOps**: DNS records in Git → CI/CD → auto-applied
- **Dynamic DNS** (nsupdate/API) for programmatic updates
- Always **audit** DNS records against IaC definitions
- Use **PR reviews** for DNS changes (they can break everything)
- Cloudflare proxy (orange cloud) adds CDN/DDoS; MX must be gray cloud
