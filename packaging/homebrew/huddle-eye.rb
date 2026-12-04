# Homebrew cask for Huddle Eye. Copy to Casks/huddle-eye.rb in the tap repository
# (tehokang/homebrew-tap) and fill in version and sha256 from scripts/release.sh output.
cask "huddle-eye" do
  version "0.1.5"
  sha256 "5bc5f6a21b984c18315acfa96f2eee92f821090c2de4038b01bc637916f1c182"

  url "https://github.com/tehokang/slack-huddle-eye/releases/download/v#{version}/HuddleEye-#{version}.zip"
  name "Huddle Eye"
  desc "Per-speaker talk timer overlay for Slack huddles"
  homepage "https://github.com/tehokang/slack-huddle-eye"

  depends_on macos: :ventura

  app "Huddle Eye.app"

  zap trash: "~/Library/Preferences/me.tehokang.huddle-eye.plist"
end
