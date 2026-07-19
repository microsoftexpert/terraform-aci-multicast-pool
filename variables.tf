variable "multicast_pool" {
  description = <<-EOT
    The ACI multicast address pool to manage (resource aci_multicast_pool, class
    fvnsMcastAddrInstP, DN uni/infra/maddrns-{name}).

    A multicast address pool is a fabric-scoped access-policy object — a named
    reservoir of multicast group addresses that the fabric hands out for
    multicast-enabled forwarding (e.g. PIM / GIPo range allocation). It sits
    directly under uni/infra and takes no parent DN. The minimal call (only
    `name`) produces an empty pool with no address blocks; the Terraform
    orchestrator annotation is preserved so the object is identifiable in APIC.

    object({
      name        = string                                     # REQUIRED, immutable (force-new; part of the DN). 1-64 chars.
      annotation  = optional(string, "orchestrator:terraform")  # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                      # Display alias shown in the APIC GUI.
      description = optional(string, null)                      # Free-form description.
    })
  EOT

  type = object({
    name        = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  })

  validation {
    condition     = length(var.multicast_pool.name) >= 1 && length(var.multicast_pool.name) <= 64
    error_message = "multicast_pool.name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.multicast_pool.name))
    error_message = "multicast_pool.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
}

variable "multicast_address_blocks" {
  description = <<-EOT
    Multicast address blocks (ranges) under this pool (resource
    aci_multicast_pool_block, class fvnsMcastAddrBlk, DN
    uni/infra/maddrns-{name}/fromaddr-[{from}]-toaddr-[{to}]), as a map keyed by
    a stable natural key — typically "{from}-{to}". Empty (the default) creates
    a pool with no address blocks.

    Per the provider's own guidance, this module manages blocks exclusively
    through the dedicated aci_multicast_pool_block resource and never sets the
    pool's own nested multicast_address_block attribute, so the two mechanisms
    are never combined against the same pool.

    map(object({
      from        = string                                     # REQUIRED. First multicast IP of the block, e.g. "224.0.0.40".
      to          = string                                      # REQUIRED. Last multicast IP of the block, e.g. "224.0.0.44".
      name        = optional(string, null)                      # Optional block name.
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
    }))
  EOT

  type = map(object({
    from        = string
    to          = string
    name        = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, b in var.multicast_address_blocks : b.name == null || (length(b.name) >= 1 && length(b.name) <= 64)
    ])
    error_message = "Every multicast_address_blocks[*].name, when set, must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition = alltrue([
      for k, b in var.multicast_address_blocks : b.name == null || can(regex("^[a-zA-Z0-9_.:-]+$", b.name))
    ])
    error_message = "Every multicast_address_blocks[*].name, when set, may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
}
