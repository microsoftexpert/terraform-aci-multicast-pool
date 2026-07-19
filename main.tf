# ── Keystone: the multicast address pool ────────────────────────────────────────
# The multicast address pool (fvnsMcastAddrInstP) is a fabric-scoped access-policy
# object; its id is the Distinguished Name uni/infra/maddrns-{name}. It sits
# directly under uni/infra and takes no parent DN. `name` is immutable — it is
# encoded in the DN, so changing it forces a new pool.
resource "aci_multicast_pool" "this" {
  name = var.multicast_pool.name

  annotation  = var.multicast_pool.annotation
  name_alias  = var.multicast_pool.name_alias
  description = var.multicast_pool.description
}

# ── Children: multicast address blocks (ranges) ─────────────────────────────────
# One aci_multicast_pool_block (fvnsMcastAddrBlk) per entry, iterated with
# for_each over a keyed map so inserts/removals never churn the whole set and
# addressing is stable. Each block is created under the pool via
# multicast_pool_dn = the pool's DN. The provider's own docs warn not to combine
# this resource with the pool's nested multicast_address_block attribute, so this
# module manages blocks exclusively through aci_multicast_pool_block and never
# sets multicast_address_block on the keystone.
resource "aci_multicast_pool_block" "this" {
  for_each = var.multicast_address_blocks

  multicast_pool_dn = aci_multicast_pool.this.id
  from              = each.value.from
  to                = each.value.to
  name              = each.value.name
  annotation        = each.value.annotation
  name_alias        = each.value.name_alias
  description       = each.value.description
}
