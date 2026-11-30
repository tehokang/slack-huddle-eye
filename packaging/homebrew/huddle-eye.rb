# Homebrew cask for Huddle Eye. Copy to Casks/huddle-eye.rb in the tap repository
# (tehokang/homebrew-tap) and fill in version and sha256 from scripts/release.sh output.
cask "huddle-eye" do
  version "0.1.2"
  sha256 "1c235013586987f90427e403af08b30c610096b90817f82f19e885d9a1bdd106"

  url "https://github.com/tehokang/slack-huddle-eye/releases/download/v#{version}/HuddleEye-#{version}.zip"
  name "Huddle Eye"
  desc "Per-speaker talk timer overlay for Slack huddles"
  homepage "https://github.com/tehokang/slack-huddle-eye"

  depends_on macos: :ventura

  app "Huddle Eye.app"

  zap trash: "~/Library/Preferences/me.tehokang.huddle-eye.plist"
end
