#!/usr/bin/ruby
#
# Copyright 2026 Ian Lewis
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

require "bundler"

content = File.read("rbenv/Gemfile.lock")
lockfile = Bundler::LockfileParser.new(content)

abort("Missing CHECKSUMS section in Gemfile.lock") unless lockfile.checksums

checksums_section = content.split(/^CHECKSUMS\s*$/m)[1]&.split(/^\S/m)&.first
checksum_names = checksums_section.to_s.lines.filter_map do |line|
  # Matches lines like: "  rake (13.2.1) sha256=..."
  Regexp.last_match(1) if line =~ /^\s+(\S+\s+\([^)]+\))\s+/
end

missing = lockfile.specs.reject do |spec|
  next true if spec.name == "bundler" || !spec.source.is_a?(Bundler::Source::Rubygems)

  # Handles both pure-ruby ("foo (1.0.0)") and platform-specific ("foo (1.0.0-x86_64-linux)")
  version_with_platform = if spec.platform == Gem::Platform::RUBY
    spec.version.to_s
  else
    "#{spec.version}-#{spec.platform}"
  end

  checksum_names.include?("#{spec.name} (#{version_with_platform})")
end

abort("Missing lockfile checksums for: #{missing.map(&:full_name).join(", ")}") if missing.any?
