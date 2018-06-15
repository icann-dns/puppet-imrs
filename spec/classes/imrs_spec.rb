require 'spec_helper'
require 'rspec-puppet-utils'
require 'pp'

describe 'imrs' do
  let(:node) { 'imrs.example.com' }
  let(:params) do
    {
      operational: true,
      location: {
        'country' => 'United States',
        'region' => 'NorthAmerica',
        'state' => 'Virginia',
        'town' => 'Reston',
      },
      zones: { 'test' => {} },
      # enable_identity: true,
      # enable_http: true,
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
        context 'exported resources' do
          subject { exported_resources }

          it do
            is_expected.to contain_nagios_service(
              'imrs.example.com_HTTP_ZONE_test',
            ).with(
              ensure: 'present',
              use: 'generic-service',
              host_name: 'imrs.example.com',
              service_description: 'HTTP_ZONE_test',
              check_command: 'check_nrpe_args!check_http_zone!test',
            )
          end
          it do
            is_expected.to contain_zabbix_host('imrs.example.com').with(
              ensure: 'present',
              operational: true,
              groupids: ['2', '8', '26'],
              templateids: ['10105'],
            )
          end
          it do
            is_expected.to contain_nexpose_host('imrs.example.com').with(
              ensure: 'present',
              nexpose_site: 'lroot',
              operational: true,
              require: 'Nexpose_site[lroot]',
            )
          end
        end
      end
      describe 'Change Defaults' do
        context 'operational' do
          before(:each) { params.merge!(operational: false) }
          it { is_expected.to compile }
          context 'exported resources' do
            subject { exported_resources }

            it do
              is_expected.to contain_zabbix_host(
                'imrs.example.com',
              ).with_operational(false)
            end
            it do
              is_expected.not_to contain_nagios_service(
                'imrs.example.com_HTTP_ZONE_test',
              )
            end
          end
        end
        context 'location' do
          before(:each) { params.merge!(location: { 'region' => 'Europe' }) }
          it { is_expected.to compile }
          context 'exported resources' do
            subject { exported_resources }

            it do
              is_expected.to contain_zabbix_host('imrs.example.com').with(
                ensure: 'present',
                operational: true,
                groupids: ['2', '8', '27'],
                templateids: ['10105'],
              )
            end
          end
        end
        context 'zones' do
          before(:each) { params.merge!(zones: { 'foobar' => {} }) }
          it { is_expected.to compile }
          context 'exported resources' do
            subject { exported_resources }

            it do
              is_expected.to contain_nagios_service(
                'imrs.example.com_HTTP_ZONE_foobar',
              ).with(
                ensure: 'present',
                use: 'generic-service',
                host_name: 'imrs.example.com',
                service_description: 'HTTP_ZONE_foobar',
                check_command: 'check_nrpe_args!check_http_zone!foobar',
              )
            end
          end
        end
      end
      describe 'check bad type' do
        context 'operational' do
          before(:each) { params.merge!(operational: 'foobar') }
          it { is_expected.to raise_error(Puppet::Error) }
        end
        context 'location' do
          before(:each) { params.merge!(location: true) }
          it { is_expected.to raise_error(Puppet::Error) }
        end
        context 'zones' do
          before(:each) { params.merge!(zones: true) }
          it { is_expected.to raise_error(Puppet::Error) }
        end
        context 'enable_identity' do
          before(:each) { params.merge!(enable_identity: 'foobar') }
          it { is_expected.to raise_error(Puppet::Error) }
        end
        context 'enable_http' do
          before(:each) { params.merge!(enable_http: 'foobar') }
          it { is_expected.to raise_error(Puppet::Error) }
        end
      end
    end
  end
end
