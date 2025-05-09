# == Class: imrs
#
class imrs (
  Boolean       $operational,
  Hash          $location,
  Hash          $zones,
  Boolean       $enable_identity,
  Boolean       $enable_http,
  String        $nsid,
  Boolean       $enable_zabbix,
  Array[String] $zabbix_template_id,
) {
  $region_groupid = $location['region'] ? {
    'NorthAmerica'          => '26',
    'Europe'                => '27',
    'LatinAmericaCaribbean' => '28',
    'Africa'                => '29',
    'AsiaPacific'           => '30',
    'Development'           => '72',
    default                 => '72'
  }
  $facts_dir = $facts['kernel']  ? {
    'FreeBSD' => '--puppet-facts-dir /var/puppet/facts.d ',
    default   => '',
  }
  $cron_command = "/usr/local/bin/zone_check.py ${facts_dir} --zone arpa.,.,root-servers.net. --puppet-facts l.root-servers.net"

  if $enable_zabbix {
    @@z_host { $facts['networking']['fqdn']:
      ensure      => present,
      operational => $operational,
      groupids    => ['2', '8', $region_groupid],
      templateids => $zabbix_template_id,
    }
  }
  if $enable_identity {
    class { 'imrs::identity':
      location => $location,
      nsid     => $nsid,
    }
  }
  if $enable_http {
    class { 'imrs::http':
      location => $location,
      host_id  => $nsid,
    }
  }
}
