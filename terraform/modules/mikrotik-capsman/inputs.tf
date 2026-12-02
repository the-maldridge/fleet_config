variable "wifi" {
  description = "WiFi SSIDs and PSKs"
  type = map(list(object({
    ssid   = string
    band   = optional(list(string), ["5ghz"])
    auth   = optional(list(string), ["wpa2-psk", "wpa3-psk"])
    psk    = string
    hide   = optional(bool, false)
    master = optional(bool, false)
  })))
}

variable "networks" {
  description = "Reference to networks that are provided on this router"
  type        = map(string)
}

variable "interfaces" {
  description = "References to VLANs"
  type        = list(string)
}

variable "bridge" {
  description = "Reference to the Bridge"
  type        = string
}

variable "aps" {
  description = <<-EOT
    Per-AP radio channel plan, keyed by CAP identity. Channels are given as
    channel numbers; the module maps them to frequencies. Radios without an
    entry (or with a null channel) fall through to the auto-channel rule.
  EOT
  type = map(object({
    ch_2g    = optional(number)
    ch_5g    = optional(number)
    width_2g = optional(string, "20mhz")
    width_5g = optional(string, "20/40mhz")
  }))
  default = {}

  validation {
    condition     = alltrue([for ap in values(var.aps) : ap.ch_2g == null || contains(range(1, 14), ap.ch_2g)])
    error_message = "ch_2g must be a 2.4GHz channel number between 1 and 13."
  }

  validation {
    condition = alltrue([
      for ap in values(var.aps) : ap.ch_5g == null || contains(concat(range(36, 65, 4), range(100, 145, 4), range(149, 166, 4)), ap.ch_5g)
    ])
    error_message = "ch_5g must be a valid 5GHz channel number (36-64, 100-144, 149-165)."
  }

  validation {
    condition = alltrue([
      for ap in values(var.aps) : ap.ch_5g == null || var.allow_dfs || !contains(concat(range(52, 65, 4), range(100, 145, 4)), ap.ch_5g)
    ])
    error_message = "ch_5g is a DFS channel; set allow_dfs = true to permit it."
  }
}

variable "allow_dfs" {
  description = "Permit DFS channels (52-144) in the per-AP plan"
  type        = bool
  default     = false
}
