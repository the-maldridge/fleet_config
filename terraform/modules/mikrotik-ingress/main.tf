locals {
  # Flatten the per-host allow lists into one filter rule each.
  one_to_one_allow = merge([
    for name, o in var.one_to_one : {
      for i, a in o.allow : "${name}/${i}" => merge(a, { internal = o.internal, name = name })
    }
  ]...)
}

# ---- Ordering -------------------------------------------------------------

# Marker separating specific rules (pinholes) from catch-all rules (1:1).  Rules
# are only positioned at creation time (place_before is ForceNew and is never
# read back), so pinholes are created ahead of this marker and 1:1 rules after
# it.  That way a pinhole on a 1:1 host's public IP is never shadowed, no matter
# what order entries are added in.
resource "routeros_ip_firewall_nat" "one_to_one_marker" {
  chain   = "dstnat"
  action  = "passthrough"
  comment = "ingress: 1:1 rules below"
}

# ---- Pinholes -------------------------------------------------------------

resource "routeros_ip_firewall_nat" "pinhole" {
  for_each = var.pinholes

  chain             = "dstnat"
  action            = "dst-nat"
  protocol          = each.value.protocol
  in_interface_list = var.upstream_list
  dst_address       = each.value.dst
  dst_port          = each.value.port
  to_addresses      = each.value.to_addr
  to_ports          = each.value.to_port
  comment           = "pinhole: ${coalesce(each.value.comment, each.key)}"
  place_before      = routeros_ip_firewall_nat.one_to_one_marker.id
}

resource "routeros_ip_firewall_filter" "pinhole" {
  for_each = var.pinholes

  chain                = "forward"
  action               = "accept"
  connection_nat_state = "dstnat" # only traffic that was actually forwarded by a NAT rule
  protocol             = each.value.protocol
  in_interface_list    = var.upstream_list
  dst_address          = each.value.to_addr
  dst_port             = coalesce(each.value.to_port, each.value.port)
  src_address_list     = each.value.src_list
  comment              = "pinhole: ${coalesce(each.value.comment, each.key)}"
  place_before         = var.forward_before
}

# ---- 1:1 NAT --------------------------------------------------------------

resource "routeros_ip_address" "public" {
  for_each = { for k, o in var.one_to_one : k => o if o.manage_address }

  address   = "${each.value.public}/32"
  interface = var.wan_interface
  comment   = "1:1 ${each.key}"
}

resource "routeros_ip_firewall_nat" "one_to_one_dst" {
  for_each = var.one_to_one

  chain             = "dstnat"
  action            = "dst-nat"
  in_interface_list = var.upstream_list
  dst_address       = each.value.public
  to_addresses      = each.value.internal
  comment           = "1:1 in: ${coalesce(each.value.comment, each.key)}"

  depends_on = [routeros_ip_firewall_nat.one_to_one_marker]
}

resource "routeros_ip_firewall_nat" "one_to_one_src" {
  for_each = var.one_to_one

  chain              = "srcnat"
  action             = "src-nat"
  out_interface_list = var.upstream_list
  src_address        = each.value.internal
  to_addresses       = each.value.public
  comment            = "1:1 out: ${coalesce(each.value.comment, each.key)}"
  place_before       = var.srcnat_before
}

resource "routeros_ip_firewall_filter" "one_to_one_allow" {
  for_each = local.one_to_one_allow

  chain                = "forward"
  action               = "accept"
  connection_nat_state = "dstnat"
  in_interface_list    = var.upstream_list
  dst_address          = each.value.internal
  protocol             = each.value.protocol
  dst_port             = each.value.ports
  src_address_list     = each.value.src_list
  comment              = "1:1 allow: ${each.value.name}"
  place_before         = var.forward_before
}

resource "routeros_ip_firewall_filter" "one_to_one_allow_all" {
  for_each = { for k, o in var.one_to_one : k => o if o.allow_all }

  chain                = "forward"
  action               = "accept"
  connection_nat_state = "dstnat"
  in_interface_list    = var.upstream_list
  dst_address          = each.value.internal
  comment              = "1:1 allow all: ${each.key}"
  place_before         = var.forward_before
}
