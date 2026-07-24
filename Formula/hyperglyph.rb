class Hyperglyph < Formula
  desc "Trackpad gesture launcher: draw shapes and tap zones to run actions"
  homepage "https://github.com/patrick201936395/hyperglyph"
  url "https://github.com/patrick201936395/hyperglyph/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "646ff173933bb1426c444513f9a5df58c9ae18cc213881b455262f5d0ad682f7"
  license "MIT"
  head "https://github.com/patrick201936395/hyperglyph.git", branch: "main"

  depends_on xcode: ["26.0", :build]
  depends_on macos: :sequoia

  def install
    # SPM's own sandbox conflicts with Homebrew's; keep caches inside the build dir.
    system "swift", "build",
           "--disable-sandbox",
           "--configuration", "release",
           "--product", "Hyperglyph",
           "--cache-path", buildpath/"spm-cache"
    bin_path = Utils.safe_popen_read(
      "swift", "build", "--configuration", "release",
      "--cache-path", (buildpath/"spm-cache").to_s, "--show-bin-path"
    ).chomp

    app = prefix/"Hyperglyph.app"
    (app/"Contents/MacOS").mkpath
    (app/"Contents/Resources").mkpath
    cp "#{bin_path}/Hyperglyph", app/"Contents/MacOS/Hyperglyph"
    cp "Resources/Info.plist", app/"Contents/Info.plist"
    (app/"Contents/PkgInfo").write "APPL????"

    # OpenMultitouchSupport ships as a dynamic XCFramework slice — bundle it.
    frameworks = Dir["#{bin_path}/**/*.framework"] +
                 Dir[buildpath/".build/artifacts/**/macos-*/*.framework"]
    unless frameworks.empty?
      (app/"Contents/Frameworks").mkpath
      frameworks.uniq(&File.method(:basename)).each do |framework|
        cp_r framework, app/"Contents/Frameworks/"
      end
      system "install_name_tool", "-add_rpath", "@executable_path/../Frameworks",
             app/"Contents/MacOS/Hyperglyph"
    end

    system "codesign", "--force", "--deep", "--sign", "-", app

    (bin/"hyperglyph").write <<~SCRIPT
      #!/bin/bash
      exec open "#{opt_prefix}/Hyperglyph.app" "$@"
    SCRIPT
  end

  def caveats
    <<~EOS
      Hyperglyph is a menu-bar app. Start it with:
        hyperglyph
      or copy it into /Applications (recommended for a stable
      Accessibility permission grant):
        cp -R #{opt_prefix}/Hyperglyph.app /Applications/

      Grant Accessibility access when prompted — it is required for
      keyboard-shortcut actions and scroll blocking while drawing.
      Note: the build is ad-hoc signed, so reinstalling/upgrading
      changes its signature and macOS will require the Accessibility
      grant to be removed and re-added.
    EOS
  end

  test do
    assert_path_exists prefix/"Hyperglyph.app/Contents/MacOS/Hyperglyph"
    system "codesign", "--verify", prefix/"Hyperglyph.app"
  end
end
