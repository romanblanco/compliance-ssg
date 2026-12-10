# frozen_string_literal: true

require 'minitest/autorun'
require 'yaml'

class MetadataTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)
  VERSION = File.read(File.join(ROOT, 'src/content.Dockerfile'))
                .match(/ENV REVISION=\$\{REVISION:-v(\d+\.\d+\.\d+)\}/)[1]
  MINORS = { 8 => 0..10, 9 => 0..9, 10 => 0..3 }.freeze

  def test_datastreams_cover_supported_minors
    expected = MINORS.flat_map { |major, minors| minors.map { |minor| "RHEL-#{major}.#{minor}" } }

    assert_equal expected.sort, rhel_datastreams.keys.sort
  end

  def test_playbooks_cover_supported_majors
    assert_equal MINORS.keys.map { |major| "RHEL-#{major}" }.sort, playbooks.keys.sort
  end

  def test_metadata_matches_generated_content_version
    [
      [datastreams, 'scap-security-guide'],
      [playbooks, 'scap-security-guide-rule-playbooks']
    ].each do |matrix, package|
      matrix.each_value do |entries|
        assert_equal 1, entries.size
        assert_equal "#{package}-#{VERSION}", entries.first.fetch('package')
        assert_equal VERSION, entries.first.fetch('version')
        assert_equal "https://github.com/ComplianceAsCode/content/tarball/v#{VERSION}",
                     entries.first.fetch('source_url')
      end
    end
  end

  def test_generated_datastreams_exist
    return unless ENV['CHECK_GENERATED_CONTENT'] == '1'

    rhel_datastreams.each do |rhel, entries|
      major = rhel.match(/\ARHEL-(\d+)\.\d+\z/)[1]
      entries.each do |entry|
        path = File.join(ROOT, 'content/datastreams', "rhel#{major}",
                         entry.fetch('package'), "ssg-rhel#{major}-ds.xml")
        assert File.file?(path) && File.size?(path), "Missing datastream: #{path}"
      end
    end
  end

  private

  def datastreams
    YAML.safe_load_file(File.join(ROOT, 'content/ssg-datastreams.yaml')).fetch('supported')
  end

  def rhel_datastreams
    datastreams.select { |name, _| name.start_with?('RHEL-') }
  end

  def playbooks
    YAML.safe_load_file(File.join(ROOT, 'content/ssg-ansible-tasks.yaml')).fetch('supported')
  end
end
