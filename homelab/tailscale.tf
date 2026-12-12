# Tailnet DNS — Global Nameserver(s) for the tailnet.
# Devices that accept Tailscale DNS will forward all non-MagicDNS queries here.
# Pi-hole on gandalf handles ad-blocking and local DNS records (pi.hole,
# the *.vigihome.net wildcard). The k3s nodes opt out with
# --accept-dns=false so they never depend on Pi-hole themselves.
resource "tailscale_dns_nameservers" "global" {
  nameservers = [
    var.homelab_dns_nameserver_ip,
  ]
}

# MagicDNS lets devices reach each other by short name (e.g. gandalf,
# macbook-pro) without configuring DNS suffixes. Default-on in admin UI but
# made explicit here.
resource "tailscale_dns_preferences" "main" {
  magic_dns = true
}

# Tailnet policy file.
#
# The core rules: tailnet members reach homelab-tagged servers on any port
# (how a laptop or phone reaches services on gandalf), and homelab-tagged
# servers reach each other for intra-cluster traffic (k3s agent join,
# kubelet, etc.). The rest are commented where they're defined.
#
# No `*:*` allow-all rule. A device that isn't tagged `tag:homelab` and
# isn't a tailnet member can't reach anything on the homelab side. New
# servers added later need: (a) `sudo tailscale up
# --advertise-tags=tag:homelab`, (b) an entry in `tagOwners` if a new tag
# is introduced, and (c) a Tailnet Lock signature from a signing node, or
# they join but can't reach any peer.
resource "tailscale_acl" "main" {
  acl = jsonencode({
    tagOwners = {
      # Servers in the home lab (gandalf today, Pis later). Only tailnet
      # admins can apply this tag — prevents a random tailnet member from
      # spoofing a homelab node.
      "tag:homelab" = ["autogroup:admin"]
      # No tag for CI: nothing from GitHub joins the tailnet. Tailnet Lock
      # refuses unsigned nodes, and a credential that lets GitHub add nodes
      # is the foothold the lock exists to close.
    }

    acls = [
      # Tailnet members (you, plus anyone you ever share into the tailnet)
      # reach homelab-tagged servers on any port. Covers Jellyfin / Pi-hole
      # / Uptime Kuma access from your laptop and phone via Tailscale.
      {
        action = "accept"
        src    = ["autogroup:member"]
        dst    = ["tag:homelab:*"]
      },
      # Homelab nodes can talk to each other (gandalf today, future Pi
      # workers tomorrow). Necessary for k3s agent join, kubelet API,
      # cluster-internal traffic over the tailnet.
      {
        action = "accept"
        src    = ["tag:homelab"]
        dst    = ["tag:homelab:*"]
      },
      # Tailnet members can route to the public internet via exit nodes.
      # Without this, Tailscale's control plane strips `Hostinfo.RoutableIPs`
      # (the exit-node advertisement) from peer netmaps as a "won't help
      # you anyway" optimization — even when the routes are approved in
      # the device's per-machine settings. Symptom: `tailscale exit-node
      # list` from a member device says "no exit nodes found" despite an
      # advertised + approved exit node existing in the tailnet.
      # `autogroup:internet` is Tailscale's special destination representing
      # everything external to the tailnet, accessible via exit nodes.
      {
        action = "accept"
        src    = ["autogroup:member"]
        dst    = ["autogroup:internet:*"]
      },
      # Tailnet members reach gandalf's own LAN address through the
      # 192.168.50.135/32 route that gandalf advertises (see autoApprovers).
      # Pi-hole answers *.vigihome.net with this LAN address first and the
      # tailnet address second, and some browsers (Firefox) wait out a
      # connect timeout on the first answer before trying the second.
      # Making the LAN address reachable off-LAN removes that stall for
      # every client. A tag destination only covers a node's own tailnet
      # addresses, not routes it advertises, so the route needs its own rule.
      {
        action = "accept"
        src    = ["autogroup:member"]
        dst    = ["192.168.50.135:*"]
      },
    ]

    ssh = [
      # Tailscale SSH default: members can SSH into their own devices
      # (the "check" action requires reauth). Carried over from the
      # admin UI default.
      {
        action = "check"
        src    = ["autogroup:member"]
        dst    = ["autogroup:self"]
        users  = ["autogroup:nonroot", "root"]
      },
      # Members can SSH into homelab-tagged servers as `nickv` or `root`.
      {
        action = "accept"
        src    = ["autogroup:member"]
        dst    = ["tag:homelab"]
        users  = ["nickv", "root"]
      },
    ]

    # No nodeAttrs: Tailscale Funnel (publishing a device to the public
    # internet) is deliberately not granted. Nothing under vigihome.net may
    # be publicly reachable, so no member should be able to enable it.

    # autoApprovers — routes that don't need a human in the admin UI
    # to click "Approve" on. Scoped narrowly: any device tagged
    # tag:homelab that advertises itself as an exit node is auto-
    # approved. Lets us re-provision pi-zero-exit (or any other home-
    # lab box) with `sudo tailscale up --advertise-exit-node` and have
    # it become a usable exit node immediately, with no admin click.
    #
    # Tag-gated by design: only nodes we've already vouched for (via
    # the auth-key + ansible flow that applies tag:homelab) can self-
    # approve exit routing. A random tailnet member device can't.
    #
    # The one subnet route is gandalf's own LAN address, a single /32 and not
    # the LAN. Only tag:homelab nodes can advertise it without a human click.
    autoApprovers = {
      exitNode = ["tag:homelab"]
      routes = {
        "192.168.50.135/32" = ["tag:homelab"]
      }
    }
  })
}
