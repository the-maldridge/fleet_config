variable "wifi" {
  description = "WiFi SSIDs and PSKs"
  type = map(list(object({
    ssid   = string
    band   = optional(list(string), ["5ghz"])
    auth   = optional(list(string), ["wpa2-psk"])
    psk    = string
    hide   = optional(bool, false)
    master = optional(bool, false)
  })))
}

variable "aps" {
  description = "Per-AP channel plan keyed by CAP identity (channel numbers)"
  type = map(object({
    ch_2g    = optional(number)
    ch_5g    = optional(number)
    width_2g = optional(string, "20mhz")
    width_5g = optional(string, "20/40mhz")
  }))
  default = {}
}

module "capsman" {
  source     = "../../modules/mikrotik-capsman"
  interfaces = [module.router.vlan_names[30]]
  wifi       = var.wifi
  aps        = var.aps
  networks   = module.router.vlan_names
  bridge     = module.router.bridge_name
}
