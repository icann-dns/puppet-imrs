require 'spec_helper'

describe 'imrs::identity' do
  let(:node) { 'foobar.example.com' }
  let(:params) do
    {
      # bind_conf_file: nil,
      location: {
        'country' => 'United States',
        'region' => 'NorthAmerica',
        'state' => 'California',
        'town' => 'Los Angeles',
      },
      # bind_conf: {},
      # nsid: {},
    }
  end

  # Puppet::Util::Log.level = :debug
  # Puppet::Util::Log.newdestination(:console)
  # This will need to get moved
  # it { pp catalogue.resources }
  on_supported_os.each do |os, facts|
    context "on #{os}" do
      let(:facts) { facts }

      if facts[:kernel] == 'FreeBSD'
        let(:file) { '/usr/local/etc/namedb/named.conf' }
      else
        let(:file) { '/etc/bind/named.conf' }
      end

      describe 'check default config' do
        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_bind__server__conf(file) }
        it do
          is_expected.to contain_bind__server__file(
            'identity.l.root-servers.org',
          ).with_content(
            %r{SOA\s+foobar.example.com},
          ).with_content(
            %r{^\s+A\s+192.0.2.1},
          ).with_content(
            %r{^\s+AAAA\s+2001:db8:1},
          ).with_content(
            %r{^\s+TXT\s+"foobar.example.com"\s+"Los Angeles"\s+"California"\s+"United States"\s+"NorthAmerica"},
          ).with_content(
            %r{^\*\s+A\s+192.0.2.1},
          ).with_content(
            %r{^\*\s+AAAA\s+2001:db8:1},
          )
        end
      end
      describe 'Change Defaults' do
        context 'bind_conf_file' do
          before(:each) { params.merge!(bind_conf_file: '/foo/bar') }
          it { is_expected.to compile }
          it { is_expected.to contain_bind__server__conf('/foo/bar') }
        end
        context 'location' do
          before(:each) do
            params.merge!(
              location: {
                'country' => 'Foobar',
                'region' => 'Foobar',
                'state' => 'Foobar',
                'town' => 'Foobar',
              },
            )
          end
          it { is_expected.to compile }
          it do
            is_expected.to contain_bind__server__file(
              'identity.l.root-servers.org',
            ).with_content(
              %r{^\s+TXT\s+"foobar.example.com"\s+"Foobar"\s+"Foobar"\s+"Foobar"\s+"Foobar"},
            )
          end
        end
        context 'topdomain' do
          let(:facts) { facts.merge(topdomain: 'l.dns.icann.org') }

          it do
            is_expected.to contain_bind__server__file(
              'identity.l.root-servers.org',
            ).with_content(
              %r{SOA\s+foobar.example.com},
            ).without_content(
              %r{^\s+A\s+192.0.2.1},
            ).without_content(
              %r{^\s+AAAA\s+2001:db8:1},
            ).without_content(
              %r{^\s+TXT\s+"foobar.example.com"\s+"Los Angeles"\s+"California"\s+"United States"\s+"NorthAmerica"},
            ).without_content(
              %r{^\*\s+A\s+192.0.2.1},
            ).without_content(
              %r{^\*\s+AAAA\s+2001:db8:1},
            ).with_content(
              %r{^\s+TXT\s+"foobar.example.com."},
            ).with_content(
              %r{^\*\s+TXT\s+"foobar.example.com."},
            )
          end
        end
        context 'topdomain and nsid' do
          before(:each) { params.merge!(nsid: 'foobar') }
          let(:facts) { facts.merge(topdomain: 'l.dns.icann.org') }

          it do
            is_expected.to contain_bind__server__file(
              'identity.l.root-servers.org',
            ).with_content(
              %r{SOA\s+foobar\.},
            ).without_content(
              %r{^\s+A\s+192.0.2.1},
            ).without_content(
              %r{^\s+AAAA\s+2001:db8:1},
            ).without_content(
              %r{^\s+TXT\s+"foobar.example.com"\s+"Los Angeles"\s+"California"\s+"United States"\s+"NorthAmerica"},
            ).without_content(
              %r{^\*\s+A\s+192.0.2.1},
            ).without_content(
              %r{^\*\s+AAAA\s+2001:db8:1},
            ).with_content(
              %r{^\s+TXT\s+"foobar."},
            ).with_content(
              %r{^\*\s+TXT\s+"foobar."},
            )
          end
        end
      end
      describe 'check bad type' do
        context 'bind_conf_file' do
          before(:each) { params.merge!(bind_conf_file: true) }
          it { is_expected.to raise_error(Puppet::Error) }
        end
        context 'bind_conf' do
          before(:each) { params.merge!(bind_conf: true) }
          it { is_expected.to raise_error(Puppet::Error) }
        end
        context 'location' do
          before(:each) { params.merge!(location: true) }
          it { is_expected.to raise_error(Puppet::Error) }
        end
      end
    end
  end
end
