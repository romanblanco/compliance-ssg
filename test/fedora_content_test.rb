# frozen_string_literal: true

require 'minitest/autorun'
require 'yaml'

class FedoraContentTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)
  VERSION = File.read(File.join(ROOT, 'src/content.Dockerfile'))
                .match(/ENV REVISION=\$\{REVISION:-v(\d+\.\d+\.\d+)\}/)[1]
  BENCHMARK = 'xccdf_org.ssgproject.content_benchmark_FEDORA'

  def test_metadata_matches_upstream_build
    assert_equal 'fedora', metadata.fetch('product')
    assert_equal "scap-security-guide-#{VERSION}", metadata.fetch('package')
    assert_equal VERSION, metadata.fetch('version')
    assert_equal "https://github.com/ComplianceAsCode/content/tarball/v#{VERSION}",
                 metadata.fetch('source_url')
    assert_equal BENCHMARK, metadata.fetch('benchmark_id')
    versions = metadata.fetch('upstream_cpe_versions')
    assert versions.all? { |version| version.match?(/\A\d+\z/) }
    assert_equal versions.uniq.sort_by(&:to_i), versions
  end

  def test_fedora_catalog_lists_supported_releases_and_profiles
    supported = YAML.safe_load_file(File.join(ROOT, 'content/ssg-datastreams.yaml')).fetch('supported')
    fedora = supported.select { |name, _| name.start_with?('FEDORA-') }

    refute_empty fedora
    assert_includes fedora.keys, 'FEDORA-45.0'
    fedora.each do |platform, packages|
      match = /\AFEDORA-(\d+)\.0\z/.match(platform)
      refute_nil match, "Invalid Fedora platform: #{platform}"
      assert_includes metadata.fetch('upstream_cpe_versions'), match[1]
      assert_equal 1, packages.size
      assert_equal metadata.fetch('package'), packages.first.fetch('package')
      assert_equal metadata.fetch('version'), packages.first.fetch('version')
      assert_equal metadata.fetch('source_url'), packages.first.fetch('source_url')
      assert_includes packages.first.fetch('profiles').keys, 'standard'
    end
  end

  def test_generated_datastream_matches_metadata
    skip 'Generated content not requested' unless ENV['CHECK_GENERATED_CONTENT'] == '1'

    path = File.join(ROOT, 'content/datastreams/fedora', metadata.fetch('package'), 'ssg-fedora-ds.xml')
    assert File.file?(path) && File.size?(path), "Missing datastream: #{path}"

    content = File.read(path)
    assert_includes content, "id=\"#{BENCHMARK}\""
    releases = content.scan(/<cpe-dict:cpe-item name="cpe:\/o:fedoraproject:fedora:(\d+)"/).flatten
    assert_equal metadata.fetch('upstream_cpe_versions'), releases.uniq.sort_by(&:to_i)
    assert_match(/<xccdf-1\.2:Profile\s+id="xccdf_org\.ssgproject\.content_profile_standard"/, content)
  end

  private

  def metadata
    YAML.safe_load_file(File.join(ROOT, 'content/ssg-fedora-content.yaml'))
  end
end
