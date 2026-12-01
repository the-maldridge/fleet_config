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
      static_routes = [
        { destination = "0.0.0.0/0", next_hop = "172.16.34.1" },
      ]
      management_services = {
        telnet_server            = false
        web_management_plaintext = false
        web_management_ssl       = true
        tftp_server              = false
      }
      snmp_communities = {
        public = {}
      }
      dhcp_snooping = {
        # core0 has snooping VLANs and trust but no global
        # "dhcp-snooping" line, so it is not enforcing. Flip this to
        # true only once trk1 is known to be the sole path to DHCP.
        enabled = true
        vlans   = ["lan", "trust", "media", "mgmt"]
        trusted = ["trk1"]
      }
      authorization_groups = {
        # The "monitor" local user is assigned to this group on the
        # switch. Rules are enforced only if `show authorization` reports
        # a Commands method other than None.
        readonly = [
          { command = "display memory" },
          { command = "no page" },
          { command = "no paging" },
          { command = "show cpuload per-cpu" },
          { command = "show interface" },
          { command = "show interface counters" },
          { command = "show memory" },
          { command = "show summary" },
          { command = "show update" },
          { command = "show version" },
          { command = "top memory" },
        ]
      }
      # Restricts "monitor" to the readonly commands as soon as it is
      # applied; check the monitoring that logs in as it still works.
      command_authorization = "local"
      igmp = {
        filter_unknown_multicast = true
        vlans                    = ["media"]
      }
      system_settings = {
        # Ports 25-26 (management links) use third-party optics.
        allow_unsupported_transceivers = true
        dhcp_config_file_update        = false
        dhcp_image_file_update         = false
        activate_software_update       = false
        activate_provision             = false
      }
      # edge0 (priority 0) is root; core0 reaches it through trk1.
      spanning_tree = {
        enabled = true
      }
      stp_port_priority = {
        trk1 = 4
        trk2 = 4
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

  static_routes         = try(local.switches[terraform.workspace].static_routes, [])
  management_services   = try(local.switches[terraform.workspace].management_services, null)
  snmp_communities      = try(local.switches[terraform.workspace].snmp_communities, {})
  dhcp_snooping         = try(local.switches[terraform.workspace].dhcp_snooping, null)
  stp_port_priority     = try(local.switches[terraform.workspace].stp_port_priority, {})
  authorization_groups  = try(local.switches[terraform.workspace].authorization_groups, {})
  command_authorization = try(local.switches[terraform.workspace].command_authorization, null)
  igmp                  = try(local.switches[terraform.workspace].igmp, null)
  spanning_tree         = try(local.switches[terraform.workspace].spanning_tree, null)
  system_settings       = try(local.switches[terraform.workspace].system_settings, null)
}
