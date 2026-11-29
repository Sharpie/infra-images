require 'spec_helper_docker'

require 'resolv'
require 'playwright'

context 'Playwright Server' do
  before :context do
    set :docker_container, 'playwright'
  end

  describe port(8080) do
    it { should be_listening }
  end

  describe command('playwright --version') do
    its(:exit_status) { should eq 0 }
    # The server rejects clients with a different major.minor version.
    its(:stdout) { should match(/^Version #{Regexp.escape(Playwright::COMPATIBLE_PLAYWRIGHT_VERSION)}$/) }
  end

  describe command('printenv PLAYWRIGHT_VERSION') do
    its(:stdout) { should eq "#{Playwright::COMPATIBLE_PLAYWRIGHT_VERSION}\n" }
  end

  it 'can open browsers' do
    # The server listens on IPv4 only and the container may have
    # several addresses on a dual-stack network.
    ip_addr = command('hostname -i').stdout.split.find { |a| Resolv::IPv4::Regex.match?(a) }
    expect(ip_addr).not_to be_nil

    Playwright.connect_to_browser_server("ws://#{ip_addr}:8080/ws", browser_type: 'chromium') do |browser|
      page = browser.new_page

      page.goto('https://icanhazip.com')
      content = page.query_selector('body pre').inner_html.chomp

      expect(content).to match(Regexp.union(Resolv::IPv4::Regex,Resolv::IPv6::Regex))
    end
  end
end
