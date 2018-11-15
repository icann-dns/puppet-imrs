# == Class: zone_distribution
#
class imrs::http (
  Hash   $location,
  String $host_id,
) {
  $dir_base = $::kernel ? {
    'FreeBSD' => '/usr/local/www',
    default   => '/srv/http',
  }
  $www_root = "${dir_base}/zone_distribution"
  if str2bool($::ipv6_capable) {
    $vhost = {
      'zone_distribution' => {
        ipv6_enable       => true,
        listen_ip         => get_addresses('nginx', true, true, false),
        ipv6_listen_ip    => get_addresses('nginx', true, false, true),
        add_header        => { 'HostId' => $host_id },
        autoindex         => 'on',
        ssl               => true,
        ssl_cert          => '/etc/ssl/certs/puppet_self_signed_http.l.root-servers.org.pem',
        ssl_key           => '/etc/ssl/private/puppet_self_signed_http.l.root-servers.org.key',
        ssl_protocols     => 'TLSv1 TLSv1.1 TLSv1.2',
        www_root          => $www_root,
      },
    }
  } else {
    $vhost = {
      'zone_distribution' => {
        listen_ip         => get_addresses('nginx', true, true, false),
        add_header        => { 'HostId' => $host_id },
        autoindex         => 'on',
        ssl               => true,
        ssl_cert          => '/etc/ssl/certs/puppet_self_signed_http.l.root-servers.org.pem',
        ssl_key           => '/etc/ssl/private/puppet_self_signed_http.l.root-servers.org.key',
        ssl_protocols     => 'TLSv1 TLSv1.1 TLSv1.2',
        www_root          => $www_root,
      },
    }
  }
  file {[$dir_base , $www_root]:
    ensure  => directory;
  }
  file {[
    "${www_root}/root.txt",
    "${www_root}/arpa.txt",
    "${www_root}/root-servers.net.txt",
  ]:
    ensure  => present,
    content => 'File not Generated check back in 5 minutes',
    replace => false;
  }
  file{'/usr/local/bin/update_web_zone.sh':
    ensure  => present,
    mode    => '0500',
    content => template('imrs/usr/local/bin/update_web_zone.sh.erb'),
  }
  cron {'/usr/local/bin/update_web_zone.sh':
    ensure  => present,
    command => '/usr/local/bin/update_web_zone.sh',
    minute  => '*/5',
    require => File['/usr/local/bin/update_web_zone.sh', $www_root];
  }
  self_signed {'http.l.root-servers.org':
    country      => $location['country'],
    state        => $location['state'],
    locality     => $location['town'],
    organisation => 'ICANN',
    unit         => 'LROOT',
  }
  include nginx
  create_resources('nginx::resource::vhost', $vhost)
  Self_signed<| |> -> Nginx::Resource::Vhost<| |>
}
