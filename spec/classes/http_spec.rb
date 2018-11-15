require 'spec_helper'
require 'rspec-puppet-utils'

describe 'imrs::http' do
  let(:node) { 'http.example.com' }
  let(:params) do
    {
      location: {
        'country' => 'United States',
        'region' => 'NorthAmerica',
        'state' => 'Virginia',
        'town' => 'Reston',
      },
    }
  end

  before(:each) do
    MockFunction.new('get_addresses') do |f|
      f.stub.returns(['192.0.2.1'])
    end
  end

  # Puppet::Util::Log.level = :debug
  # Puppet::Util::Log.newdestination(:console)
  # This will need to get moved
  # it { pp catalogue.resources }
  on_supported_os.each do |os, facts|
    context "on #{os}" do
      let(:facts) { facts }

      describe 'check default config' do
        it { is_expected.to compile.with_all_deps }
        if facts[:kernel] == 'FreeBSD'
          let(:base_dir) { '/usr/local/www' }
        else
          let(:base_dir) { '/srv/http' }
        end
        ['', '/zone_distribution'].each do |dir|
          it do
            is_expected.to contain_file(
              "#{base_dir}#{dir}",
            ).with_ensure('directory')
          end
        end
        [
          '/zone_distribution/root.txt',
          '/zone_distribution/arpa.txt',
          '/zone_distribution/root-servers.net.txt',
        ].each do |zone_file|
          it do
            is_expected.to contain_file("#{base_dir}#{zone_file}").with(
              ensure: 'present',
              content: 'File not Generated check back in 5 minutes',
              replace: false,
            )
          end
        end
        it do
          is_expected.to contain_file('/usr/local/bin/update_web_zone.sh').with(
            ensure: 'present',
            mode: '0500',
          ).with_content(
            %r{WEB_FOLDER=#{base_dir}/zone_distribution},
          )
        end
        it do
          is_expected.to contain_cron('/usr/local/bin/update_web_zone.sh').with(
            ensure: 'present',
            command: '/usr/local/bin/update_web_zone.sh',
            minute: '*/5',
          )
        end
        it do
          is_expected.to contain_self_signed('http.l.root-servers.org').with(
            country: 'United States',
            state: 'Virginia',
            locality: 'Reston',
            organisation: 'ICANN',
            unit: 'LROOT',
          )
        end
      end
      describe 'Change Defaults' do
        context 'location' do
          let(:params) do
            {
              location: {
                'country' => 'foobar',
                'region' => 'foobar',
                'state' => 'foobar',
                'town' => 'foobar',
              },
            }
          end

          it { is_expected.to compile }
          it do
            is_expected.to contain_self_signed('http.l.root-servers.org').with(
              country: 'foobar',
              state: 'foobar',
              locality: 'foobar',
              organisation: 'ICANN',
              unit: 'LROOT',
            )
          end
        end
      end
      describe 'check bad type' do
        context 'location' do
          before(:each) { params.merge!(location: true) }
          it { is_expected.to raise_error(Puppet::Error) }
        end
      end
    end
  end
end
