# Wraps Gem::Version for release tags: current MAJOR.MINOR.PATCH versions, the
# dated and 0.x versions inherited from upstream, and development versions.
class Calver
  attr_reader :version

  def initialize(version_string)
    @version_string = version_string
    @version = Gem::Version.new(version_string)
  end

  def > (other)
    @version > other.version
  end

  def < (other)
    @version < other.version
  end

  def == (other)
    @version == other.version
  end

  def prerelease?
    @version.prerelease?
  end

  def to_s
    @version_string
  end

  def to_release_tag
    "v#{@version_string}"
  end

  def self.from_release_tag(tag)
    new(tag.sub(/^v/, ""))
  end
end
