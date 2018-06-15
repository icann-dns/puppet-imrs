# == Class: zone_distribution
#
class imrs::http_files {

  $dir_base = $::kernel ? {
    'FreeBSD' => '/usr/local/www',
    default   => '/srv/http',
  }
  file {
    $dir_base:
      ensure  => directory;
    "${dir_base}/zone_distribution":
      ensure  => directory;
    "${dir_base}/zone_distribution/root.txt":
      ensure  => present,
      content => 'File not Generated check back in 5 minutes',
      replace => false;
    "${dir_base}/zone_distribution/arpa.txt":
      ensure  => present,
      content => 'File not Generated check back in 5 minutes',
      replace => false;
    "${dir_base}/zone_distribution/root-servers.net.txt":
      ensure  => present,
      content => 'File not Generated check back in 5 minutes',
      replace => false;
    '/usr/local/bin/update_web_zone.sh':
      ensure  => present,
      mode    => '0500',
      content => template('zone_distribution/usr/local/bin/update_web_zone.sh.erb'),
      require => [File["${dir_base}/zone_distribution"]];
  }

  cron {
    '/usr/local/bin/update_web_zone.sh':
      ensure  => present,
      command => '/usr/local/bin/update_web_zone.sh',
      minute  => '*/5',
      require => File['/usr/local/bin/update_web_zone.sh'];
  }
}
