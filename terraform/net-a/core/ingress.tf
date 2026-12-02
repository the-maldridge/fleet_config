module "ingress" {
  source = "../../modules/mikrotik-ingress"

  upstream_list  = module.router.upstream_list
  wan_interface  = module.router.vlan_names[20]
  srcnat_before  = module.router.srcnat_rule_id
  forward_before = module.router.forward_drop_rule_id

  pinholes = {
    ssh-bastion = { port = "22", to_addr = "172.16.34.3", to_port = "22" }
  }
}
