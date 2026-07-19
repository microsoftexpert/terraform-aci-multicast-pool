# 💙 Cisco ACI **Multicast Pool** Terraform Module

> Manage a Cisco ACI **multicast address pool** and its address-block ranges (classes `fvnsMcastAddrInstP` + `fvnsMcastAddrBlk`, DN `uni/infra/maddrns-{name}`) as one typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-2-2E7D32)

## 🧩 Overview

This module manages a multicast address pool and its address blocks as one coherent, secure-by-default unit:

- 📡 **The multicast pool** (`aci_multicast_pool.this`) — a named, fabric-scoped reservoir of multicast group addresses, addressed by the Distinguished Name `uni/infra/maddrns-{name}` directly under `uni/infra`.
- 🧱 **Address blocks** (`aci_multicast_pool_block.this`) — the multicast address ranges (`fvnsMcastAddrBlk`) carved out of the pool, created with `for_each` over a typed map keyed by a stable natural key.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform` so Terraform-managed objects are identifiable in APIC), `name_alias`, and `description` on both the pool and each block.
- 🔑 **Scope, not credentials** — the multicast pool is a fabric/access-policy object with no parent DN; authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** multicast pools reserve the group-address space that fabric multicast (PIM) and GIPo allocation draw from. A dedicated, identifiable pool keeps that address space deliberately partitioned instead of colliding with ranges reserved elsewhere in the fabric.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  mp["terraform-aci-multicast-pool (this module)"]:::this
  fvns["aci_multicast_pool - class fvnsMcastAddrInstP - DN uni/infra/maddrns-{name}"]:::keystone
  pim["Fabric multicast / PIM configuration (out of scope, consumed by name/DN)"]:::ext

  apic -->|"provider configured by caller"| mp
  mp -->|"manages"| fvns
  mp -->|"consumed by name/DN, no typed relation in current schema"| pim

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The multicast pool is a fabric/access-policy root object. It takes no parent DN and emits an `id` (its DN,
`uni/infra/maddrns-{name}`) that fabric multicast (PIM) or GIPo-allocation configuration references by name
out of band — as of the current provider schema, no other resource exposes a typed `relation_to_*`
attribute pointing at a multicast pool.

## 🧬 What this module builds

```mermaid
graph TD
  n["multicast_pool.name (required, immutable)"]:::in
  meta["annotation / name_alias / description"]:::in
  this["aci_multicast_pool.this (keystone, fvnsMcastAddrInstP)"]:::this
  bmap["multicast_address_blocks (map, keyed by \"{from}-{to}\")"]:::in
  blk["aci_multicast_pool_block.this[k] (for_each, fvnsMcastAddrBlk)"]:::child
  oid["output: id (DN uni/infra/maddrns-{name})"]:::out
  onm["output: name"]:::out
  obdn["output: multicast_address_block_dns"]:::out

  n --> this
  meta --> this
  this --> oid
  this --> onm
  bmap --> blk
  this -->|"multicast_pool_dn"| blk
  blk --> obdn

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef child fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_multicast_pool` | `this` | 1 (keystone) | The multicast address pool / group-address namespace (`fvnsMcastAddrInstP`). |
| `aci_multicast_pool_block` | `this` | 0-n (`for_each`) | Multicast address blocks carved out of the pool (`fvnsMcastAddrBlk`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None — the multicast pool is a fabric/access-policy object directly under `uni/infra` (no parent DN). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`multicast_pool.name` is immutable.** It is encoded in the pool's DN (`uni/infra/maddrns-{name}`) — changing it forces replacement of the pool and, server-side, every address block under it.
- ⚠️ **Do not combine the pool's nested `multicast_address_block` attribute with `aci_multicast_pool_block`.** The provider's own documentation warns against managing the same pool's blocks both ways; this module standardizes on the dedicated `aci_multicast_pool_block` resource and never sets `multicast_address_block` on the keystone.
- ℹ️ **`aci_multicast_pool` and `aci_multicast_pool_block` are both classic (SDKv2) resources** in this provider line. Neither exposes typed `relation_to_*` attributes or `annotations`/`tags` lists — only the singular `annotation` field is present on each.
- ⚠️ **`aci_multicast_pool_block` has no `parent_dn` attribute.** Its only parent-reference field is `multicast_pool_dn` — there is no deprecated attribute to avoid here; this module always wires it from the keystone's `id`.
- ℹ️ **No other resource in the current provider schema exposes a typed relation to a multicast pool.** Consumers (fabric multicast / PIM configuration) reference this pool by name or DN out of band, not through a wired Terraform relationship.
- ℹ️ **`id` is the DN** (`uni/infra/maddrns-{name}`), computed by APIC at create. It is the value downstream consumers use to reference this pool.

## 🔑 Required APIC Roles & Privileges

- **Create / delete a multicast pool and its address blocks:** the `access-admin` role (or a custom role with **fabric access-policy** write privilege), scoped to the security domain governing fabric access policies — typically infrastructure-wide (`all`) rather than a single tenant, since `uni/infra` objects are shared across tenants.
- **Referenced by fabric multicast / PIM configuration:** **read** on the pool for whatever construct consumes it by name.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the provider's own default (`insecure = true`, skip TLS verification) is not a safe steady state.
- No parent object is required — the pool is created directly under the fabric's `uni/infra` container, so there is no tenant, application profile, or other parent to stand up first.
- A non-overlapping multicast address range (224.0.0.0-239.255.255.255) reserved for this pool's blocks — the APIC arbitrates address conflicts between pools, not this module.

## 📁 Module Structure

```
terraform-aci-multicast-pool/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # multicast_pool object + multicast_address_blocks map — deeply typed, secure defaults, heredoc schema, validations
├── main.tf          # aci_multicast_pool.this (keystone) + aci_multicast_pool_block.this (for_each children)
├── outputs.tf       # id (the DN) first, then name / multicast_address_block_dns
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name = "fabric-mcast-pool"
  }

  multicast_address_blocks = {
    "224.0.0.40-224.0.0.44" = { from = "224.0.0.40", to = "224.0.0.44" }
  }
}

output "multicast_pool_dn" {
  value = module.multicast_pool.id # reference this pool by name/DN from fabric multicast / PIM configuration
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `multicast_pool` | `object({...})` | caller (pool name + metadata tail) |
| `multicast_address_blocks` | `map(object({...}))` | caller (multicast address blocks, keyed by `"{from}-{to}"`) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Multicast pool DN (`uni/infra/maddrns-{name}`) — primary reference | fabric multicast / PIM / L3Out configuration referencing this pool by name/DN (out of band) |
| `name` | Multicast pool name | composition / audit |
| `multicast_address_block_dns` | Map of block key → block DN | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a pool with secure defaults</strong></summary>

```hcl
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name = "fabric-mcast-pool"
  }
}
```

> 💡 The minimal call creates only the pool, with no address blocks. `annotation` is preserved as `orchestrator:terraform`, so the object is identifiable as Terraform-managed in APIC.
</details>

<details><summary><strong>2 · Description and GUI alias</strong></summary>

```hcl
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name        = "fabric-mcast-pool"
    name_alias  = "Fabric-Multicast-Pool"
    description = "Multicast address pool reserved for fabric PIM configuration"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN.
</details>

<details><summary><strong>3 · A single address block</strong></summary>

```hcl
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name = "fabric-mcast-pool"
  }

  multicast_address_blocks = {
    "224.0.0.40-224.0.0.44" = { from = "224.0.0.40", to = "224.0.0.44" }
  }
}
```

> ℹ️ Blocks are managed exclusively through `aci_multicast_pool_block` — the module never sets the pool's own nested `multicast_address_block` attribute, avoiding the conflict the provider's docs warn against.
</details>

<details><summary><strong>4 · Multiple non-overlapping address blocks</strong></summary>

```hcl
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name = "fabric-mcast-pool"
  }

  multicast_address_blocks = {
    "224.0.0.40-224.0.0.44"   = { from = "224.0.0.40", to = "224.0.0.44" }
    "225.1.1.1-225.1.1.100"   = { from = "225.1.1.1", to = "225.1.1.100" }
    "239.255.0.1-239.255.0.9" = { from = "239.255.0.1", to = "239.255.0.9" }
  }
}
```

> 💡 Blocks are keyed by a stable natural key (`"{from}-{to}"`) so adding or removing one block never churns the others.
</details>

<details><summary><strong>5 · A named address block</strong></summary>

```hcl
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name = "fabric-mcast-pool"
  }

  multicast_address_blocks = {
    "224.0.0.40-224.0.0.44" = {
      from = "224.0.0.40"
      to   = "224.0.0.44"
      name = "testing-1"
    }
  }
}
```

> ℹ️ The optional block `name` is a display label distinct from the map key — the key drives `for_each` addressing, the `name` field is cosmetic in APIC.
</details>

<details><summary><strong>6 · Block-level description and alias</strong></summary>

```hcl
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name = "fabric-mcast-pool"
  }

  multicast_address_blocks = {
    "224.0.0.40-224.0.0.44" = {
      from        = "224.0.0.40"
      to          = "224.0.0.44"
      name_alias  = "pim-anycast-rp-range"
      description = "Reserved for PIM Anycast-RP addressing"
    }
  }
}
```

</details>

<details><summary><strong>7 · A single-address block (from == to)</strong></summary>

```hcl
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name = "fabric-mcast-pool"
  }

  multicast_address_blocks = {
    "239.0.0.1-239.0.0.1" = { from = "239.0.0.1", to = "239.0.0.1" }
  }
}
```

> ℹ️ A block may reserve a single address by setting `from` and `to` to the same value.
</details>

<details><summary><strong>8 · Fully-annotated pool and block metadata</strong></summary>

```hcl
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name        = "fabric-mcast-pool"
    name_alias  = "Fabric-Multicast-Pool"
    description = "Multicast address pool reserved for fabric PIM configuration"
  }

  multicast_address_blocks = {
    "224.0.0.40-224.0.0.44" = {
      from        = "224.0.0.40"
      to          = "224.0.0.44"
      name        = "testing-1"
      name_alias  = "pim-anycast-rp-range"
      description = "Reserved for PIM Anycast-RP addressing"
    }
  }
}
```

</details>

<details><summary><strong>9 · A custom annotation marker</strong></summary>

```hcl
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name       = "fabric-mcast-pool"
    annotation = "orchestrator:terraform:infra-team"
  }
}
```

> 🔒 Keep the `orchestrator:terraform` prefix so Terraform-managed objects stay identifiable in APIC. This suite defaults `annotation` to `orchestrator:terraform`; override it only to extend, not to erase, that marker.
</details>

<details><summary><strong>10 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to fabric access-policy
# management only — not a fabric-wide admin.
provider "aci" {
  # username    = "svc-access-admin"    # an access-admin role, write-scoped
  #                                      # to fabric access policies
  # private_key = var.apic_private_key  # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "multicast_pool" {
  source         = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"
  multicast_pool = { name = "fabric-mcast-pool" }
}
```

> 🔒 Multicast pools are fabric-wide access-policy objects; scope the operating login to `access-admin` rather than a tenant-admin or full fabric admin. Prefer signature-based (X.509) auth for automation to avoid APIC login-rate thresholds.
</details>

<details><summary><strong>11 · Many pools from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  multicast_pools = {
    "fabric-mcast-pool"  = { name = "fabric-mcast-pool" }
    "site-a-mcast-pool"  = { name = "site-a-mcast-pool" }
    "site-b-mcast-pool"  = { name = "site-b-mcast-pool" }
  }
}

module "multicast_pools" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"
  for_each = local.multicast_pools

  multicast_pool = each.value
}

output "multicast_pool_dns" {
  value = { for k, m in module.multicast_pools : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage a fleet of pools — one per site or purpose — from a single, auditable map.
</details>

<details><summary><strong>12 · Reading outputs for downstream reference</strong></summary>

```hcl
module "multicast_pool" {
  source         = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"
  multicast_pool = { name = "fabric-mcast-pool" }
  multicast_address_blocks = {
    "224.0.0.40-224.0.0.44" = { from = "224.0.0.40", to = "224.0.0.44" }
  }
}

output "multicast_pool_dn"     { value = module.multicast_pool.id }                             # uni/infra/maddrns-fabric-mcast-pool
output "multicast_pool_blocks" { value = module.multicast_pool.multicast_address_block_dns }
```

</details>

<details><summary><strong>13 · Referencing the pool name from fabric multicast configuration</strong></summary>

```hcl
module "multicast_pool" {
  source         = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"
  multicast_pool = { name = "fabric-mcast-pool" }
  multicast_address_blocks = {
    "224.0.0.40-224.0.0.44" = { from = "224.0.0.40", to = "224.0.0.44" }
  }
}

# Fabric multicast / PIM configuration references this pool by name — the current
# provider schema has no typed relation_to_multicast_pool attribute, so the
# consuming module or manual configuration wires it out of band.
output "multicast_pool_name_for_pim" {
  value = module.multicast_pool.name
}
```

> ℹ️ Confirm the exact consuming attribute (e.g. a PIM route-map or fabric pod-policy field) against that resource's own live schema before wiring — no relation currently exists on the multicast-pool side.
</details>

<details><summary><strong>14 · Reserving distinct blocks for different purposes</strong></summary>

```hcl
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name        = "fabric-mcast-pool"
    description = "Central multicast address reservoir for fabric PIM / GIPo use"
  }

  multicast_address_blocks = {
    "224.0.0.40-224.0.0.44" = {
      from        = "224.0.0.40"
      to          = "224.0.0.44"
      description = "Reserved for PIM Anycast-RP addressing"
    }
    "225.1.1.1-225.1.1.100" = {
      from        = "225.1.1.1"
      to          = "225.1.1.100"
      description = "Reserved for application-tier multicast groups"
    }
  }
}
```

> ⚠️ Keep block descriptions specific — this pool has no typed sub-purpose field, so the `description` on each block is the only place to record intent for auditors.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → VRF → bridge domain, with a fabric-scoped multicast pool alongside</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) A fabric-scoped multicast pool — independent of any tenant, created directly
#    under uni/infra for fabric multicast (PIM) address allocation.
module "multicast_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-multicast-pool.git?ref=v1.0.0"

  multicast_pool = {
    name        = "fabric-mcast-pool"
    description = "Multicast address pool reserved for fabric PIM configuration"
  }

  multicast_address_blocks = {
    "224.0.0.40-224.0.0.44" = { from = "224.0.0.40", to = "224.0.0.44" }
  }
}

# 2) The tenant-scoped policy tree this pool's addresses ultimately support.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "core-vrf" }
}

module "bd" {
  source        = "git::https://github.com/microsoftexpert/terraform-aci-bridge-domain.git?ref=v1.0.0"
  tenant_dn     = module.tenant.id
  bridge_domain = { name = "app-bd", relation_to_vrf = { vrf_name = "core-vrf" } }
  subnets       = { "10.0.1.1/24" = { ip = "10.0.1.1/24" } }
}

output "multicast_pool_dn" { value = module.multicast_pool.id }
output "tenant_dn"         { value = module.tenant.id }
```

> 🏗️ The multicast pool is fabric-scoped and stands alongside — not underneath — the tenant-scoped tree. Both compose in the same apply: the tenant/VRF/bridge-domain chain provides L2/L3 forwarding, while the multicast pool separately reserves the group-address space that fabric multicast configuration consumes by name.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `multicast_pool` | `object({...})` | ✅ | — | The multicast address pool: `name` (required, immutable) plus the metadata tail. |
| `multicast_address_blocks` | `map(object({...}))` | ❌ | `{}` | Multicast address blocks under the pool, keyed by a stable natural key. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "multicast_pool" {
  type = object({
    name        = string                                     # REQUIRED, immutable (force-new; part of the DN), 1-64 chars
    annotation  = optional(string, "orchestrator:terraform")  # ACI annotation marker (kept identifiable)
    name_alias  = optional(string, null)                      # GUI display alias
    description = optional(string, null)                      # free-form description
  })
  # validation: name is 1-64 chars and matches ^[a-zA-Z0-9_.:-]+$ (ACI naming rules)
}

variable "multicast_address_blocks" {
  type = map(object({
    from        = string                        # REQUIRED. First multicast IP of the block, e.g. "224.0.0.40"
    to          = string                        # REQUIRED. Last multicast IP of the block, e.g. "224.0.0.44"
    name        = optional(string, null)         # Optional block name
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  }))
  default = {}
  # validation: name, when set, is 1-64 chars and matches ^[a-zA-Z0-9_.:-]+$
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Multicast pool Distinguished Name (`uni/infra/maddrns-{name}`) | Primary cross-module reference — pass by name/DN to fabric multicast / PIM configuration. |
| `name` | Multicast pool name | For composition / audit. |
| `multicast_address_block_dns` | Map of block key → block DN | For downstream reference. |

## 🧠 Architecture Notes

- **One keystone, one child kind.** `aci_multicast_pool.this` is the single resource that defines the pool; `aci_multicast_pool_block.this` is the only child kind, iterated with `for_each` over the `multicast_address_blocks` map keyed by a stable natural key (never `count`) so inserting or removing a block never churns the others.
- **No parent DN.** The multicast pool sits directly under `uni/infra` — there is no `tenant_dn` (or any other parent) input, and the keystone's `id` is the pool's own root-level DN.
- **The two block mechanisms are never combined.** The keystone's own nested `multicast_address_block` attribute is left entirely unset in this module — every block is created through the dedicated `aci_multicast_pool_block` resource, matching the provider's own guidance against mixing the two on the same pool.
- **Classic (SDKv2) shape throughout.** Neither `aci_multicast_pool` nor `aci_multicast_pool_block` exposes typed `relation_to_*` attributes or `annotations`/`tags` lists; both carry only the singular `annotation` field. There is no migrated-vs-classic ambiguity to reconcile here.
- **No inbound typed relation exists yet.** No other resource in the current provider schema references a multicast pool through a typed attribute; downstream consumption (PIM, GIPo) happens by name/DN outside this module's Terraform graph.
- **Immutable identity.** `multicast_pool.name` is force-new because it is encoded in the DN. The module's `validation` blocks reject bad names at plan time, not apply time.
- **Block key stability.** `multicast_address_blocks` is keyed by the caller (recommended: `"{from}-{to}"`), not derived automatically — this keeps addressing stable even if `from`/`to` values are later edited under the same key.
- **Secure by omission.** The minimal call preserves the `orchestrator:terraform` annotation and creates no address blocks — nothing is provisioned beyond the pool itself until the caller explicitly populates `multicast_address_blocks`.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `multicast_pool.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| `multicast_address_blocks` | `{}` — no address blocks created, no multicast range allocated by default | Populate the map explicitly with the ranges the fabric needs. |
| Nested `multicast_address_block` on the keystone | Never set — avoids the provider-documented conflict with `aci_multicast_pool_block` | Not offered; use the `multicast_address_blocks` map instead. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — the multicast pool carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `multicast_pool` object and `multicast_address_blocks` map types, runs every `name` validation, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): APIC-side address-conflict detection between overlapping blocks in different pools, name-collision checks, and the computed DN returned as `id`.

## 💬 Example Output

```text
$ terraform output
id                           = "uni/infra/maddrns-fabric-mcast-pool"
name                         = "fabric-mcast-pool"
multicast_address_block_dns  = {
  "224.0.0.40-224.0.0.44" = "uni/infra/maddrns-fabric-mcast-pool/fromaddr-[224.0.0.40]-toaddr-[224.0.0.44]"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `multicast_pool.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `multicast_pool.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `multicast_address_blocks[*].name may contain only letters, digits, and the characters _ . : -` | A block's optional `name` has spaces or unsupported characters | Remove spaces/special characters, or omit `name` entirely. |
| Changing `multicast_pool.name` wants to destroy/recreate the pool | `name` is encoded in the DN and is immutable | Treat a rename as a migration; expect the pool and its address blocks to be replaced. |
| Apply reports an address-block conflict | Two pools' address blocks overlap and both are consumed by the same fabric multicast construct | Adjust the blocks so they do not overlap, or scope pools to non-overlapping consumers. |
| Apply fails or behaves unexpectedly after also setting the pool's own `multicast_address_block` | The nested attribute was combined with `aci_multicast_pool_block` against provider guidance | Manage blocks only through `multicast_address_blocks` (this module never sets the nested attribute). |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_multicast_pool`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/multicast_pool)
- Cisco ACI provider — [`aci_multicast_pool_block`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/multicast_pool_block)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — classes `fvnsMcastAddrInstP` (multicast address pool) and `fvnsMcastAddrBlk` (multicast address block).
- Sibling modules: `terraform-aci-vlan-pool`, `terraform-aci-pim-policies`, `terraform-aci-l3-outside`, `terraform-aci-fabric-wide-settings`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
