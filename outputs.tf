output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the multicast address pool —
    uni/infra/maddrns-{name}. This is the primary cross-module reference: pass
    it by name/DN to any fabric multicast (e.g. PIM) or L3Out configuration that
    must be scoped to this pool's address range.
  EOT
  value       = aci_multicast_pool.this.id
}

output "name" {
  description = "The multicast address pool name (fvnsMcastAddrInstP.name)."
  value       = aci_multicast_pool.this.name
}

output "multicast_address_block_dns" {
  description = "Map of block key => block DN (fvnsMcastAddrBlk) for every managed multicast address block."
  value       = { for k, b in aci_multicast_pool_block.this : k => b.id }
}
