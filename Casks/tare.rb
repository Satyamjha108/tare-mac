cask "tare" do
  version "1.1.0"
  sha256 "f64f1bd507cea8fa9591c853d82d0596045f084187fc474d9665b4d7fa5c1b95"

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
