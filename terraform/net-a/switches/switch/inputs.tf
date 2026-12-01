variable "hostname" {
  type        = string
  description = "Switch hostname"
}

variable "trunks" {
  type = map(object({
    members  = list(number)
    untagged = optional(string, null)
  }))
  description = "Map of Trunk interface to Member Interfaces"
}

variable "vlans" {
  type = map(object({
    id         = number
    name       = string
    is_primary = optional(bool, false)
    is_mgmt    = optional(bool, false)
    use_dhcp   = optional(bool, false)
    tagged     = optional(list(string), [])
    untagged   = optional(list(string), [])
  }))
  description = "VLAN configuration for the switch"
}

variable "interfaces" {
  type = map(object({
    name     = string
    tagged   = optional(list(string), [])
    untagged = optional(string, "")
  }))
  default     = {}
  description = "Interface Configuration"
}

variable "static_routes" {
  type = list(object({
    destination = string
    next_hop    = string
  }))
  default     = []
  description = "Static routes, destination in CIDR form"
}

variable "management_services" {
  type = object({
    telnet_server            = optional(bool)
    web_management_plaintext = optional(bool)
    web_management_ssl       = optional(bool)
    tftp_server              = optional(bool)
  })
  default     = null
  description = "Management-plane services; null leaves them unmanaged, unset attributes are left as they are"
}

variable "snmp_communities" {
  type = map(object({
    access     = optional(string, "operator")
    restricted = optional(bool, true)
  }))
  default     = {}
  sensitive   = true
  description = "SNMP communities, keyed by community string"
}

variable "dhcp_snooping" {
  type = object({
    enabled = optional(bool, true)
    vlans   = optional(list(string), [])
    trusted = optional(list(string), [])
  })
  default     = null
  description = "DHCP snooping; vlans are keys of var.vlans, trusted are ports or trunk names. null leaves it unmanaged"
}

variable "stp_port_priority" {
  type        = map(number)
  default     = {}
  description = "Spanning-tree priority (0-15) per port or trunk name"
}

variable "authorization_groups" {
  type = map(list(object({
    command = string
    action  = optional(string, "permit")
    log     = optional(bool, false)
  })))
  default     = {}
  description = "Command-authorization groups: ordered rules per group name. Users are assigned on the switch"
}

variable "command_authorization" {
  type        = string
  default     = null
  description = "Command authorization method, \"local\" or \"none\"; null leaves it unmanaged"
}

variable "igmp" {
  type = object({
    filter_unknown_multicast = optional(bool, false)
    vlans                    = optional(list(string), [])
  })
  default     = null
  description = "IGMP; vlans are keys of var.vlans. null leaves it unmanaged"
}

variable "spanning_tree" {
  type = object({
    enabled  = optional(bool, true)
    priority = optional(number, 8)
  })
  default     = null
  description = "Switch-wide spanning tree (MSTP); null leaves it unmanaged"
}

variable "system_settings" {
  type = object({
    allow_unsupported_transceivers = optional(bool)
    dhcp_config_file_update        = optional(bool)
    dhcp_image_file_update         = optional(bool)
    activate_software_update       = optional(bool)
    activate_provision             = optional(bool)
  })
  default     = null
  description = "Switch-wide settings; unset fields are left as they are, null leaves it unmanaged"
}
