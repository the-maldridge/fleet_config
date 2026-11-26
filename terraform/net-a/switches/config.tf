locals {
  switches = {
    core0 = {
      trunks = {
        trk1 = { members = formatlist("%s", [25, 26]) }
        trk2 = { members = formatlist("%s", [23, 24]) }
      }
      vlans = {
        lan      = { id = 10, name = "LAN", is_primary = true }
        trust    = { id = 15, name = "Trusted" }
        wan      = { id = 20, name = "WAN" }
        media    = { id = 25, name = "Media" }
        mgmt     = { id = 30, name = "Management", is_mgmt = true, use_dhcp = true }
        peer     = { id = 101, name = "Peering" }
        stargate = { id = 112, name = "Stargate" }
      }
      interfaces = {
        19 = { name = "pageport", untagged = "media" }
        20 = { name = "sg0", untagged = "stargate" }
        21 = { name = "sneakyserv-ipmi", untagged = "mgmt" }
        22 = { name = "cme00", untagged = "mgmt" }
        23 = { name = "trk2-p0" }
        24 = { name = "trk2-p1" }
        25 = { name = "trk1-p0" }
        26 = { name = "trk1-p1" }
      }
    }
  }
}

module "switch" {
  source = "${path.module}/switch"

  hostname   = terraform.workspace
  trunks     = local.switches[terraform.workspace].trunks
  vlans      = local.switches[terraform.workspace].vlans
  interfaces = local.switches[terraform.workspace].interfaces
}
