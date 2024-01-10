# @param bind_conf_file pat to the bind config file
# @param bind_conf hash of bind config
# @param location the server location
# @param nsid the nsid value to use
# @param zonedir the location to store none static zones
class imrs::identity (
  Stdlib::Absolutepath $bind_conf_file,
  Hash                 $bind_conf,
  Hash                 $location,
  String               $nsid,
  Stdlib::Unixpath     $zonedir = '/etc/bind/zones',
) {
  require bind
  $zones = {
    'identity.l.root-servers.org' => [
      'type master',
      "file \"${zonedir}/identity.l.root-servers.org\"",
    ],
  }
  bind::server::conf { $bind_conf_file:
    server_id => $nsid,
    hostname  => $nsid,
    zones     => $zones,
    *         => $bind_conf,
  }

  file { $zonedir:
    ensure => directory,
    owner  => 'root',
    group  => $bind::bindgroup,
    mode   => '0750',
  }

  bind::server::file { 'identity.l.root-servers.org':
    zonedir => $zonedir,
    content => template("imrs/identity.${::topdomain}.erb"),
  }
}
