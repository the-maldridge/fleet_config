output "bridge_name" {
  description = "Name of the bridge"
  value       = routeros_interface_bridge.br0.name
}

output "vlan_names" {
  description = "Network VLAN Interface Names"
  value       = { for vlan in routeros_interface_vlan.vlan : vlan.vlan_id => vlan.name }
}

output "upstream_list" {
  description = "Interface list of upstream (WAN) interfaces"
  value       = routeros_interface_list.upstreams.name
}

output "srcnat_rule_id" {
  description = "ID of the masquerade rule; NAT rules that must win over it go before this."
  value       = routeros_ip_firewall_nat.srcnat.id
}

output "forward_drop_rule_id" {
  description = "ID of the forward default-drop rule; accept rules for new traffic go before this."
  value       = routeros_ip_firewall_filter.default_drop_forward.id
}
