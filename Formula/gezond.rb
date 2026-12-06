class Gezond < Formula
  desc "Sync an Apple Reminders shopping list to an Albert Heijn basket server"
  homepage "https://github.com/CalebSargeant/gezond"
  url "https://github.com/CalebSargeant/gezond/archive/refs/tags/v0.9.10.tar.gz"
  sha256 "1ff3c0b43d43fe1874e7118866278dbc482d714363ae2f4caf92634e1dde235f" # DevSkim: ignore DS173237
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on macos: :sonoma

  # Bundled rather than a dependency: Homebrew no longer taps a dependency's tap by itself.
  resource "remindctl" do
    url "https://github.com/openclaw/remindctl/releases/download/v0.3.9/remindctl-macos.zip"
    sha256 "6db69578bef36c83d5c40560103a10026b1fd2ecfc45c4ef695eee0ade5527ad" # DevSkim: ignore DS173237
  end

  def install
    resource("remindctl").stage { libexec.install "remindctl" }
    # Runs on /usr/bin/python3 so the macOS Reminders grant survives Homebrew Python upgrades.
    bin.install "auto_heijn.py" => "gezond"
    inreplace bin/"gezond", "/opt/homebrew/bin/remindctl", var/"auto-heijn/remindctl"
  end

  # macOS ties the Reminders grant to remindctl's path, so keep it outside the versioned keg, under the old name.
  post_install_steps do
    mkdir_p "{{var}}/auto-heijn"
    copy "{{libexec}}/remindctl", "{{var}}/auto-heijn/remindctl.new"
    move "{{var}}/auto-heijn/remindctl.new", "{{var}}/auto-heijn/remindctl" # a new inode, safe while one runs
  end

  def caveats
    <<~EOS
      Point it at your Gezond server in ~/.config/auto-heijn/config.json:
        {"list": "Shopping List", "server": "https://ah.example.com"}
      and keep the server's token in the Keychain:
        security add-generic-password -U -s auto-heijn -a bridge-token -w

      Start it (every 5 minutes while you are logged in):
        brew services start gezond
      The first run asks macOS to let remindctl use Reminders. Click Allow.
    EOS
  end

  service do
    run opt_bin/"gezond"
    run_type :interval
    interval 300
    environment_variables PYTHONUTF8: "1"
    process_type :background
    log_path var/"log/gezond.log"
    error_log_path var/"log/gezond.log"
  end

  test do
    assert_match "Reminders", shell_output("#{bin}/gezond --help")
    assert_match "0.3.9", shell_output("#{libexec}/remindctl --version")
  end
end
