class TareCli < Formula
  desc "Offline, Trash-first macOS storage cleaner CLI for developers and local AI users"
  homepage "https://github.com/Satyamjha108/tare-mac"
  url "https://github.com/Satyamjha108/tare-mac/releases/download/v1.0.0/tare-cli-1.0.0-macos.tar.gz"
  sha256 "2c7727b937acfb9d8fd46de44539bbf226d15b0ac0939c9547a3653ab110820c"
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
