# Goes in spacekit-xyz/homebrew-tap as Formula/gf-system1.rb.
# `brew install spacekit-xyz/tap/gf-system1`
# The release workflow rewrites version and the sha256 lines from SHA256SUMS.
class GfSystem1 < Formula
  desc "System 1 decision brain: CLI and MCP server for small decision brains"
  homepage "https://spacekit.xyz/system1"
  version "0.1.0"
  license "Apache-2.0"

  base = "https://github.com/spacekit-xyz/spacekit-releases/releases/download/gf-system1-v#{version}"

  on_macos do
    on_arm do
      url "#{base}/gf-system1-#{version}-aarch64-apple-darwin.tar.gz"
      sha256 "REPLACE_AARCH64_APPLE_DARWIN"
    end
    on_intel do
      url "#{base}/gf-system1-#{version}-x86_64-apple-darwin.tar.gz"
      sha256 "REPLACE_X86_64_APPLE_DARWIN"
    end
  end

  on_linux do
    on_arm do
      url "#{base}/gf-system1-#{version}-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "REPLACE_AARCH64_UNKNOWN_LINUX_GNU"
    end
    on_intel do
      url "#{base}/gf-system1-#{version}-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "REPLACE_X86_64_UNKNOWN_LINUX_GNU"
    end
  end

  def install
    bin.install "gf-system1"
  end

  test do
    assert_match "gf-system1", shell_output("#{bin}/gf-system1 --help")
  end
end
