# == Class: lroot
#
class imrs {
  require bind

  Self_signed<| |> -> Nginx::Resource::Vhost<| |>

  $www_root         = "${::zone_distribution::dir_base}/zone_distribution"
  $location         = lookup('location')
  $status           = lookup('status')
  $bind_server_conf = lookup('bind::server_conf')
  $zones            = lookup('dns::zones')

  if $::trusted['certname'] !~ /^ac\d\d\.xz-stp/ and $status['operational'] {
    $zones.keys.each |String $zone| {
      @@nagios_service{"${::fqdn}_HTTP_ZONE_${zone}":
        ensure              => present,
        use                 => 'generic-service',
        host_name           => $::fqdn,
        service_description => "HTTP_ZONE_${zone}",
        check_command       => "check_nrpe_args!check_http_zone!${zone}",
      }
    }
  }
  if str2bool($::ipv6_capable) {
    $vhost = {
      'zone_distribution' => {
        ipv6_enable       => true,
        listen_ip         => get_addresses('nginx', true, true, false),
        ipv6_listen_ip    => get_addresses('nginx', true, false, true),
        add_header        => { 'HostId' => $::fqdn },
        autoindex         => 'on',
        ssl               => true,
        ssl_cert          => "/etc/ssl/certs/puppet_self_signed_${::fqdn}.pem",
        ssl_key           => "/etc/ssl/private/puppet_self_signed_${::fqdn}.key",
        ssl_protocols     => 'TLSv1 TLSv1.1 TLSv1.2',
        www_root          => $www_root,
      },
    }
  } else {
    $vhost = {
      'zone_distribution' => {
        listen_ip         => get_addresses('nginx', true, true, false),
        add_header        => { 'HostId' => $::fqdn },
        autoindex         => 'on',
        ssl               => true,
        ssl_cert          => "/etc/ssl/certs/puppet_self_signed_${::fqdn}.pem",
        ssl_key           => "/etc/ssl/private/puppet_self_signed_${::fqdn}.key",
        ssl_protocols     => 'TLSv1 TLSv1.1 TLSv1.2',
        www_root          => $www_root,
      },
    }
  }
  if $::kernel == 'Linux' {
    $bind_server_conf_real = { '/etc/bind/named.conf' => $bind_server_conf }
    $cron_command = '/usr/local/bin/zone_check.py --zone arpa.,.,root-servers.net. --puppet-facts l.root-servers.net'
  } elsif $::kernel == 'FreeBSD' {
    $bind_server_conf_real = { '/usr/local/etc/namedb/named.conf' => $bind_server_conf }
    $cron_command = '/usr/local/bin/zone_check.py --puppet-facts-dir /var/puppet/facts.d --zone arpa.,.,root-servers.net. --puppet-facts l.root-servers.net'
  }

  create_resources(bind::server::conf, $bind_server_conf_real )
  if $::topdomain == 'l.dns.icann.org' {
    Bind::Server::Conf[keys($bind_server_conf_real)] {
      server_id => "${::un_locode}.l.root",
      hostname  => "${::un_locode}.l.root",
    }
  }
  bind::server::file { 'identity.l.root-servers.org':
    content => template("imrs/identity.${::topdomain}.erb"),
  }
  $region_groupid = $location['region'] ? {
    'NorthAmerica'          => '26',
    'Europe'                => '27',
    'LatinAmericaCaribbean' => '28',
    'Africa'                => '29',
    'AsiaPacific'           => '30',
    default                 => '26'
  }
  if $::trusted['certname'] !~ /^ac\d\d\.xz-stp/ {
    @@zabbix_host { $::fqdn:
      ensure      => present,
      operational => $status['operational'],
      groupids    => ['2', '8', $region_groupid],
      templateids => ['10105',],
    }

    @@nexpose_host { $::fqdn:
      ensure       => present,
      nexpose_site => 'lroot',
      operational  => true,
      require      => Nexpose_site['lroot'];
    }
  }

  self_signed {$::fqdn:
    country      => $location['country'],
    state        => $location['state'],
    locality     => $location['town'],
    organisation => 'ICANN',
    unit         => 'LROOT',
  }
  create_resources('nginx::resource::vhost', $vhost)
}
