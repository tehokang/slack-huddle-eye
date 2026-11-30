# Homebrew cask for Huddle Eye. Copy to Casks/huddle-eye.rb in the tap repository
# (tehokang/homebrew-tap) and fill in version and sha256 from scripts/release.sh output.
cask "huddle-eye" do
  version "0.1.1"
  sha256 "29c508fa280fa9b6c08f3b03bdbb83bb1097f6ef04262fcdc1364595a78eebbe"

  url "https://github.com/tehokang/slack-huddle-eye/releases/download/v#{version}/HuddleEye-#{version}.zip"
  name "Huddle Eye"
  desc "Per-speaker talk timer overlay for Slack huddles"
  homepage "https://github.com/tehokang/slack-huddle-eye"

  depends_on macos: ">= :ventura"

  app "Huddle Eye.app"

  zap trash: "~/Library/Preferences/me.tehokang.huddle-eye.plist"
end
