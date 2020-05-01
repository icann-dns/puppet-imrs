# == Class: imrs::identity
#
class imrs::identity (
  Stdlib::Absolutepath $bind_conf_file,
  Hash                 $bind_conf,
  Hash                 $location,
  String               $nsid,
) {
  require bind
  $bind_server_conf = {$bind_conf_file => $bind_conf}
  create_resources(bind::server::conf, $bind_server_conf)
  if $::topdomain == 'l.dns.icann.org' {
    Bind::Server::Conf[$bind_conf_file] {
      server_id => $nsid,
      hostname  => $nsid,
    }
  }
  bind::server::file { 'identity.l.root-servers.org':
    content => template("imrs/identity.${::topdomain}.erb"),
  }
}
