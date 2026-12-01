resource "aoss_static_route" "route" {
  for_each = { for r in var.static_routes : "${r.destination},${r.next_hop}" => r }

  destination = each.value.destination
  next_hop    = each.value.next_hop
}

resource "aoss_management_services" "services" {
  count = var.management_services == null ? 0 : 1

  telnet_server            = var.management_services.telnet_server
  web_management_plaintext = var.management_services.web_management_plaintext
  web_management_ssl       = var.management_services.web_management_ssl
  tftp_server              = var.management_services.tftp_server
}

resource "aoss_snmp_community" "community" {
  # The community strings are the keys, which for_each cannot take from a
  # sensitive value, so only the keys are unwrapped. The strings remain
  # sensitive in the resource itself.
  for_each = nonsensitive(toset(keys(var.snmp_communities)))

  community  = each.key
  access     = var.snmp_communities[each.key].access
  restricted = var.snmp_communities[each.key].restricted
}

resource "aoss_dhcp_snooping" "snooping" {
  count = var.dhcp_snooping == null ? 0 : 1

  enabled       = var.dhcp_snooping.enabled
  vlans         = [for v in var.dhcp_snooping.vlans : var.vlans[v].id]
  trusted_ports = var.dhcp_snooping.trusted
}

resource "aoss_spanning_tree_port" "port" {
  for_each = var.stp_port_priority

  port     = each.key
  priority = each.value
}

resource "aoss_authorization_group" "group" {
  for_each = var.authorization_groups

  name  = each.key
  rules = each.value
}

resource "aoss_command_authorization" "this" {
  count = var.command_authorization == null ? 0 : 1

  method = var.command_authorization

  # Groups exist before enforcement starts, and are removed only after it
  # stops.
  depends_on = [aoss_authorization_group.group]
}

resource "aoss_igmp" "this" {
  count = var.igmp == null ? 0 : 1

  filter_unknown_multicast = var.igmp.filter_unknown_multicast
  # Referencing the VLAN resources creates them before IGMP is enabled.
  vlans = [for v in var.igmp.vlans : aoss_vlan.vlan[v].vlan_id]
}

resource "aoss_spanning_tree" "this" {
  count = var.spanning_tree == null ? 0 : 1

  enabled  = var.spanning_tree.enabled
  priority = var.spanning_tree.priority

  # Port priorities are in place before spanning tree starts.
  depends_on = [aoss_spanning_tree_port.port]
}

resource "aoss_system_settings" "this" {
  count = var.system_settings == null ? 0 : 1

  allow_unsupported_transceivers = var.system_settings.allow_unsupported_transceivers
  dhcp_config_file_update        = var.system_settings.dhcp_config_file_update
  dhcp_image_file_update         = var.system_settings.dhcp_image_file_update
  activate_software_update       = var.system_settings.activate_software_update
  activate_provision             = var.system_settings.activate_provision
}
