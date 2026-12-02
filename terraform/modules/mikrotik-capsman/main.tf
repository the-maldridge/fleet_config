locals {
  ssids = {
    for i in flatten([
      for vlan, vlan_name in var.networks : [
        for cfg in lookup(var.wifi, vlan_name, []) : [
          for band in cfg.band : {
            name     = format("%s-%s", cfg.ssid, band)
            ssid     = cfg.ssid
            psk      = cfg.psk
            authtype = cfg.auth
            band     = band
            hide     = cfg.hide
            master   = cfg.master
            datapath = vlan
          }
        ]
      ]
    ]) : i.name => i
  }
}

output "ssids" {
  value = local.ssids
}

resource "routeros_wifi_capsman" "mgr" {
  enabled        = true
  upgrade_policy = "require-same-version"
  certificate    = "auto"
  ca_certificate = "auto"
  interfaces     = var.interfaces
}

resource "routeros_wifi_channel" "channel" {
  for_each = {
    band-2ghz = { band = "2ghz-n" }
    band-5ghz = { band = "5ghz-ax" }
  }
  name = each.key
  band = each.value.band
}

resource "routeros_wifi_datapath" "datapath" {
  for_each = { for id, net in var.networks : id => net if contains(keys(var.wifi), net) }

  name    = each.value
  vlan_id = each.key
  bridge  = var.bridge
}

resource "routeros_wifi_security" "security" {
  for_each = local.ssids

  name                 = each.key
  authentication_types = each.value.authtype
  passphrase           = each.value.psk
  encryption           = ["ccmp", "ccmp-256", "gcmp", "gcmp-256"]
}

resource "routeros_wifi_configuration" "config" {
  for_each = local.ssids

  name      = each.key
  ssid      = each.value.ssid
  hide_ssid = each.value.hide
  mode      = "ap"
  country   = "United States"

  datapath = {
    config = routeros_wifi_datapath.datapath[each.value.datapath].name
  }

  security = {
    config = routeros_wifi_security.security[each.key].name
  }

  # Only masters carry a channel; slave SSIDs inherit it from their master.
  channel = each.value.master ? {
    config = routeros_wifi_channel.channel["band-${each.value.band}"].name
  } : null
}

locals {
  band_names = {
    "2ghz" = "2ghz-n"
    "5ghz" = "5ghz-ax"
  }

  # Channel number -> center frequency (MHz)
  freq_2ghz = { for c in range(1, 14) : c => 2407 + 5 * c }
  freq_5ghz = { for c in concat(range(36, 65, 4), range(100, 145, 4), range(149, 166, 4)) : c => 5000 + 5 * c }

  masters = {
    for band in keys(local.band_names) :
    band => one([for s in local.ssids : s if s.band == band && s.master])
  }

  slaves = {
    for band in keys(local.band_names) :
    band => [for s in local.ssids : s.name if s.band == band && !s.master]
  }

  # One entry per AP radio that has a fixed channel assigned
  ap_radios = {
    for r in flatten([
      for ap, cfg in var.aps : [
        for band, ch in { "2ghz" = cfg.ch_2g, "5ghz" = cfg.ch_5g } : {
          key                    = "${ap}-${band}"
          ap                     = ap
          band                   = band
          channel                = ch
          width                  = band == "2ghz" ? cfg.width_2g : cfg.width_5g
          profile                = format("%s-ch%d-%s", band, ch, replace(band == "2ghz" ? cfg.width_2g : cfg.width_5g, "/", "_"))
          freq                   = band == "2ghz" ? local.freq_2ghz[ch] : local.freq_5ghz[ch]
        } if ch != null
      ]
    ]) : r.key => r
  }

  # Distinct (band, channel, width) tuples; shared across APs
  ap_profiles = { for r in local.ap_radios : r.profile => r... }
}

resource "routeros_wifi_channel" "ap" {
  for_each = local.ap_profiles

  name      = each.key
  band      = local.band_names[each.value[0].band]
  frequency = [tostring(each.value[0].freq)]
  width     = each.value[0].width
}

# One master configuration per distinct channel profile; clones the band's
# master SSID. Slave SSID configurations are shared.
resource "routeros_wifi_configuration" "ap_master" {
  for_each = local.ap_profiles

  name      = format("%s-%s", local.masters[each.value[0].band].ssid, each.key)
  ssid      = local.masters[each.value[0].band].ssid
  hide_ssid = local.masters[each.value[0].band].hide
  mode      = "ap"
  country   = "United States"

  datapath = {
    config = routeros_wifi_datapath.datapath[local.masters[each.value[0].band].datapath].name
  }

  security = {
    config = routeros_wifi_security.security[local.masters[each.value[0].band].name].name
  }

  channel = {
    config = routeros_wifi_channel.ap[each.key].name
  }
}

# Per-AP rules must precede the catch-all rules below (first match wins).
resource "routeros_wifi_provisioning" "ap" {
  for_each = local.ap_radios

  action               = "create-dynamic-enabled"
  identity_regexp      = "^${each.value.ap}$"
  master_configuration = routeros_wifi_configuration.ap_master[each.value.profile].name
  slave_configurations = local.slaves[each.value.band]
  supported_bands      = [local.band_names[each.value.band]]
}

resource "routeros_wifi_provisioning" "provision_5ghz" {
  depends_on = [routeros_wifi_provisioning.ap]

  action               = "create-dynamic-enabled"
  master_configuration = one([for ssid in local.ssids : ssid.name if(ssid.band == "5ghz" && ssid.master)])
  supported_bands      = ["5ghz-ax"]
  slave_configurations = [for ssid in local.ssids : ssid.name if(ssid.band == "5ghz" && !ssid.master)]
}

resource "routeros_wifi_provisioning" "provision_2ghz" {
  depends_on = [routeros_wifi_provisioning.ap]

  action               = "create-dynamic-enabled"
  master_configuration = one([for ssid in local.ssids : ssid.name if(ssid.band == "2ghz" && ssid.master)])
  supported_bands      = ["2ghz-n"]
  slave_configurations = [for ssid in local.ssids : ssid.name if(ssid.band == "2ghz" && !ssid.master)]
}

# Provisioning rules are first-match-wins and the provider creates new rules
# at the bottom of the table, so enforce the order explicitly: per-AP rules
# first, then the per-band catch-alls.
resource "routeros_move_items" "provisioning_order" {
  resource_path = "/interface/wifi/provisioning"
  sequence = concat(
    [for k in sort(keys(routeros_wifi_provisioning.ap)) : routeros_wifi_provisioning.ap[k].id],
    [
      routeros_wifi_provisioning.provision_5ghz.id,
      routeros_wifi_provisioning.provision_2ghz.id,
    ],
  )
}
