# == Class: lroot
#
class imrs (
  String $operational,
  String    $location,
  String    $zones,
  Boolean $enable_identity = true,
  Boolean $enable_http = true,
) {
  notify{$operational:}
  notify{"location ${location}":}
  notify{"zones ${zones}":}
  fail('debuging')
  $region_groupid = $location['region'] ? {
    'NorthAmerica'          => '26',
    'Europe'                => '27',
    'LatinAmericaCaribbean' => '28',
    'Africa'                => '29',
    'AsiaPacific'           => '30',
    default                 => '26'
  }
  $facts_dir = $facts['kernel']  ? {
    'FreeBSD' => '--puppet-facts-dir /var/puppet/facts.d ',
    default   => '',
  }
  $cron_command = "/usr/local/bin/zone_check.py ${facts_dir} --zone arpa.,.,root-servers.net. --puppet-facts l.root-servers.net"

  if $::trusted['certname'] !~ /^ac\d\d\.xz-stp/ and $operational {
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
  if $::trusted['certname'] !~ /^ac\d\d\.xz-stp/ {
    @@zabbix_host { $::fqdn:
      ensure      => present,
      operational => $operational,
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
  if $enable_identity {
    class { 'imrs::identity':
      location => $location,
    }
  }
  if $enable_http {
    class { 'imrs::http':
      location => $location,
    }
  }
}
