variable "upstream_list" {
  type        = string
  description = "Interface list containing the upstream (WAN) interfaces."
}

variable "wan_interface" {
  type        = string
  description = "Interface that holds the public addresses for 1:1 NAT."
}

variable "srcnat_before" {
  type        = string
  description = "ID of the masquerade rule.  1:1 source NAT rules are placed ahead of it so they win."
}

variable "forward_before" {
  type        = string
  description = "ID of the forward default-drop rule.  Accept rules are placed ahead of it."
}

variable "pinholes" {
  description = "Port forwards: traffic arriving on the upstream for `port` is sent to `to_addr`."
  default     = {}
  type = map(object({
    to_addr  = string
    port     = string           # external port or range, e.g. "2222" or "8000-8100"
    to_port  = optional(string) # defaults to `port`
    protocol = optional(string, "tcp")
    dst      = optional(string) # only match this public address (default: any)
    src_list = optional(string) # restrict sources to this address list
    comment  = optional(string)
  }))
}

variable "one_to_one" {
  description = <<-EOT
    Static public addresses mapped 1:1 to an internal host.  Inbound traffic to
    `public` is DNATed to `internal`, and the host's outbound traffic is source
    NATed to `public`.  Nothing is allowed inbound unless listed in `allow` (or
    `allow_all` is set); the NAT mapping itself does not open the firewall.
  EOT
  default     = {}
  type = map(object({
    public         = string
    internal       = string
    manage_address = optional(bool, true) # add `public` to wan_interface
    allow_all      = optional(bool, false)
    allow = optional(list(object({
      protocol = string
      ports    = optional(string) # omit for icmp / any port
      src_list = optional(string)
    })), [])
    comment = optional(string)
  }))
}
