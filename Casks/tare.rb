cask "tare" do
  version "1.0.0"
  sha256 "0036a580bc7bf1dd20468a2173a695eca669b52bbc56f8397cdb7c07806d06fd"

  url "https://github.com/Satyamjha108/tare-mac/releases/download/v#{version}/Tare-#{version}.dmg"
  name "Tare"
  desc "Zero-dependency, offline, Trash-first macOS storage cleaner & CLI for developers and local AI users"
  homepage "https://github.com/Satyamjha108/tare-mac"

  depends_on macos: ">= :sonoma"
  depends_on arch: :arm64

  app "Tare.app"
  binary "#{appdir}/Tare.app/Contents/Helpers/tare"

  caveats <<~EOS
    Tare is ad-hoc signed. If macOS Gatekeeper blocks the first launch, run:
      xattr -cr "/Applications/Tare.app"

    The companion CLI is also linked as `tare`:
      tare scan
      tare audit-ollama
      tare clean --safe --dry-run
  EOS

  zap trash: [
    "~/Library/Application Support/Tare",
    "~/Library/Preferences/com.satyamjha.tare.plist",
  ]
end
