class TareCli < Formula
  desc "Offline, Trash-first macOS storage cleaner CLI for developers and local AI users"
  homepage "https://github.com/Satyamjha108/tare-mac"
  url "https://github.com/Satyamjha108/tare-mac/releases/download/v1.1.0/tare-cli-1.1.0-macos.tar.gz"
  sha256 "1fc158562220c9587ddf06df18076e1a30d0f0cdfb091ab060b3f0737e53f0b2"
  license "MIT"

  depends_on :macos
  depends_on arch: :arm64

  def install
    bin.install "tare"
  end

  test do
    assert_match "tare #{version}", shell_output("#{bin}/tare version")
  end
end
