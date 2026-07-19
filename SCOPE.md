# SCOPE.md — terraform-aci-multicast-pool

## Design intent

This module manages a single Cisco ACI **multicast address pool** (`aci_multicast_pool`, class
`fvnsMcastAddrInstP`, DN `uni/infra/maddrns-{name}`) together with its **address blocks** as one coherent
unit, so a fabric's named multicast group-address reservoir and the ranges carved out of it are authored,
versioned, and reviewed atomically. The multicast pool is the keystone; address blocks (`aci_multicast_pool_block`,
class `fvnsMcastAddrBlk`) are meaningless on their own — each is a slice of multicast addresses carved out of
exactly one pool — so they live here. The multicast pool is a fabric-scoped access-policy object that sits
directly under `uni/infra`; it takes no parent DN. Constructs that consume a multicast address range (e.g.
PIM / GIPo configuration) are owned by their own modules and reference this pool by name/DN out of band —
the current provider schema exposes no typed `relation_to_*` attribute pointing at a multicast pool from any
other resource.

## In scope

- `aci_multicast_pool.this` — the multicast address pool (single keystone): `name` and the metadata tail
  (`annotation`, `name_alias`, `description`).
- `aci_multicast_pool_block.this` — multicast address blocks under the pool, created with `for_each` over a
  typed `multicast_address_blocks` map keyed by a stable natural key (typically `"{from}-{to}"`).

## Out of scope / consumed by DN

- The pool's own nested `multicast_address_block` attribute is intentionally left unset — the provider's own
  documentation warns against combining it with the dedicated `aci_multicast_pool_block` resource, and this
  module standardizes on the dedicated resource for all address blocks.
- Any fabric multicast (PIM), L3Out, or GIPo-allocation configuration that draws addresses from this pool is
  owned by its own module and consumes this pool's `id` / `name` by reference. As of the current provider
  schema, no other resource exposes a typed relation to `aci_multicast_pool` — consumption is out of band
  (by name/DN), not a wired Terraform relationship.
- The fabric access-policy tree above `uni/infra` (attachable access entity profiles, interface/switch
  profiles) is owned by its own modules; this module does not reach upward into it.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `multicast_pool` | `object({ name, annotation, name_alias, description })` | caller |
| `multicast_address_blocks` | `map(object({ from, to, name, annotation, name_alias, description }))` | caller |

The multicast pool is a fabric/access-policy-scoped object — it takes **no** parent DN, and it never takes
credentials or the APIC URL (those are provider/caller configuration).

## 🔑 Required APIC Roles & Privileges

- Role `access-admin` (or a custom role with **fabric access-policy** write privilege) scoped to the `all`
  (or infra-scoped) security domain, to create/modify the multicast pool and its address blocks. Access-policy
  objects under `uni/infra` are fabric-wide, not tenant-scoped, so this is typically an infrastructure-team
  role rather than a tenant-admin one.
- **Read** on any fabric multicast / PIM / L3Out construct that will reference this pool by name.

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the
  provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the
  provider's own default (`insecure = true`, skip TLS verification) is not a safe steady state.
- No parent object is required — the pool is created directly under the fabric's `uni/infra` container.
- A non-overlapping multicast address range (224.0.0.0-239.255.255.255) reserved for this pool's blocks
  before defining `multicast_address_blocks` — the APIC, not this module, arbitrates address conflicts.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Multicast pool DN (`uni/infra/maddrns-{name}`) | fabric multicast / PIM / L3Out configuration referencing this pool by name/DN (out of band) |
| `name` | Multicast pool name | composition / audit |
| `multicast_address_block_dns` | Map of block key → block DN | audits / downstream reference |

## Provider gotchas

- `multicast_pool.name` is immutable (force-new) — it is encoded in the pool's DN (`uni/infra/maddrns-{name}`),
  so changing it replaces the pool and everything under it, including its address blocks.
- `aci_multicast_pool` and `aci_multicast_pool_block` are both classic (SDKv2) resources in this provider
  line — neither exposes typed `relation_to_*` attributes or `annotations`/`tags` lists; only the singular
  `annotation` field is present on each.
- `aci_multicast_pool_block` has no `parent_dn` attribute — its only parent-reference field is
  `multicast_pool_dn`, which this module always wires from the keystone's `id`. There is no deprecated
  attribute to avoid here.
- The provider's own resource documentation explicitly warns not to combine the pool's nested
  `multicast_address_block` attribute with the separate `aci_multicast_pool_block` resource on the same pool
  — this module manages blocks exclusively through the latter.
- `from` / `to` must be valid multicast IPv4 addresses (224.0.0.0-239.255.255.255); the APIC, not this
  module, validates and arbitrates overlap with other pools at apply time.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_multicast_pool.this` and address blocks
  are a `for_each` map keyed by a stable natural key (never `count`), so inserting a block never churns the
  others.
- Per this suite's scope convention, the multicast pool takes no parent DN — it is a fabric/access-policy
  object directly under `uni/infra`, not a tenant-scoped child.
- Per this suite's secure-by-default convention, the minimal call (`name` only) preserves the
  `orchestrator:terraform` annotation and creates no address blocks until the caller populates the
  `multicast_address_blocks` map — nothing permissive by omission.
- Per this suite's type-is-the-contract convention, block names are validated for length and ACI naming
  rules at plan time, and the module never sets the keystone's nested `multicast_address_block` attribute so
  it never conflicts with the dedicated child resource.
- Per this suite's identity convention, the pool `id` (its DN) is emitted first, followed by `name`, and a
  map of address-block DNs, for downstream wiring.
