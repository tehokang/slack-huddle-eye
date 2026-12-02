# Homebrew cask for Huddle Eye. Copy to Casks/huddle-eye.rb in the tap repository
# (tehokang/homebrew-tap) and fill in version and sha256 from scripts/release.sh output.
cask "huddle-eye" do
  version "0.1.4"
  sha256 "43f734e12679c521707cc3365338a5900096139c51fe5431345ed3c2de728b8e"

  url "https://github.com/tehokang/slack-huddle-eye/releases/download/v#{version}/HuddleEye-#{version}.zip"
  name "Huddle Eye"
  desc "Per-speaker talk timer overlay for Slack huddles"
  homepage "https://github.com/tehokang/slack-huddle-eye"

  depends_on macos: :ventura

  app "Huddle Eye.app"

  zap trash: "~/Library/Preferences/me.tehokang.huddle-eye.plist"
end
