require "test_helper"
require "open3"
require "tmpdir"
require "yaml"

class ReleaseWorkflowTest < ActiveSupport::TestCase
  setup do
    skip "Release shell steps target Linux runners" unless RUBY_PLATFORM.include?("linux")
  end

  test "the first release of a series is patch 0 and later commits count up" do
    with_remote do |dir, remote|
      assert_equal "1.0.0", release!(dir)
      git!(dir, "commit", "--allow-empty", "-m", "next")
      assert_equal "1.0.1", release!(dir)
      assert_equal git!(dir, "rev-parse", "HEAD").strip, git!(remote, "rev-parse", "v1.0.1^{commit}").strip
      assert_equal %w[v1.0.0 v1.0.1], remote_tags(remote)
    end
  end

  test "a commit that already has a version keeps it" do
    with_remote do |dir, remote|
      assert_equal "1.0.0", release!(dir)
      assert_equal "1.0.0", release!(dir)
      git!(dir, "commit", "--allow-empty", "-m", "tagged by hand")
      git!(dir, "tag", "-a", "v1.0.4", "-m", "annotated")
      git!(dir, "push", "origin", "v1.0.4")
      assert_equal "1.0.4", release!(dir)
      assert_equal %w[v1.0.0 v1.0.4], remote_tags(remote)
    end
  end

  test "patch numbers follow only well-formed tags of the configured series" do
    with_remote do |dir|
      git!(dir, "commit", "--allow-empty", "-m", "older")
      %w[v1.0.7 v1.0.08 v1.0.9-rc.1 v1.00.12 v1.1.3 v10.0.20 v2026.11.2].each { |tag| git!(dir, "tag", tag) }
      git!(dir, "push", "origin", "--tags")
      git!(dir, "commit", "--allow-empty", "-m", "candidate")
      assert_equal "1.0.8", release!(dir)
      git!(dir, "commit", "--allow-empty", "-m", "new series")
      assert_equal "1.1.4", release!(dir, series: "1.1")
      git!(dir, "commit", "--allow-empty", "-m", "next major")
      assert_equal "2.0.0", release!(dir, series: "2.0")
    end
  end

  test "a number another run took moves the release to the next one" do
    with_remote do |dir, remote|
      git!(dir, "commit", "--allow-empty", "-m", "raced")
      git!(dir, "push", "origin", "HEAD:refs/tags/v1.0.0")
      git!(dir, "commit", "--allow-empty", "-m", "candidate")
      bin = File.join(dir, "bin")
      FileUtils.mkdir_p(bin)
      # The first tag listing misses the other run's tag, as if it landed just after.
      File.write(File.join(bin, "git"), <<~SH)
        #!/bin/sh
        if [ "$1" = ls-remote ] && [ ! -e "#{dir}/listed" ]; then touch "#{dir}/listed"; exit 0; fi
        exec #{real_git} "$@"
      SH
      File.chmod(0755, File.join(bin, "git"))
      assert_equal "1.0.1", release!(dir, extra_env: { "PATH" => "#{bin}:#{ENV.fetch('PATH')}" })
      assert File.exist?(File.join(dir, "listed"))
      assert_equal git!(dir, "rev-parse", "HEAD").strip, git!(remote, "rev-parse", "v1.0.1^{commit}").strip
    end
  end

  test "a commit main has moved past is left to the newer release" do
    with_remote do |dir, remote|
      git!(dir, "commit", "--allow-empty", "-m", "newer")
      git!(dir, "push", "origin", "HEAD:refs/heads/main")
      git!(dir, "checkout", "--quiet", "HEAD~1")
      success, outputs, log = release(dir, push_main: false)
      assert success, log
      assert_equal "release=false\n", outputs
      assert_includes log, "main has moved on"
      assert_empty remote_tags(remote)
      git!(dir, "checkout", "--quiet", "-")
      assert_equal "1.0.0", release!(dir)
    end
  end

  test "releases need a MAJOR.MINOR series and the main branch" do
    with_remote do |dir, remote|
      %w[1 1.0.0 01.0 1.01 v1.0 1.x].each do |series|
        success, _, output = release(dir, series: series)
        assert_not success, series
        assert_includes output, "VERSION_SERIES must be MAJOR.MINOR"
      end
      success, _, output = release(dir, ref: "refs/heads/feature")
      assert_not success
      assert_includes output, "Releases are made from main"
      assert_empty remote_tags(remote)
    end
  end

  test "floating tags move only for the newest release" do
    commit = "0123456789abcdef0123456789abcdef01234567"
    refs = %w[refs/tags/v1.0.2 refs/tags/v1.0.10 refs/tags/v0.9.4 refs/tags/v2.0.0-beta refs/tags/mobile-v3.0.0].join("\n")
    assert_equal [ "1.0.10", "sha-#{commit}", "1.0", "1", "latest", "stable" ], image_tags("1.0.10", commit, refs)
    assert_equal [ "1.0.2", "sha-#{commit}" ], image_tags("1.0.2", commit, refs)

    push = job_step("merge", "Merge and push Docker image")
    assert_equal "${{ steps.tags.outputs.tags }}", push.fetch("env").fetch("TAGS")
    assert_includes push.fetch("run"), "--tag=${IMAGE}:${tag}"
    assert_equal "${{ steps.tags.outputs.tags }}", workflow.dig("jobs", "merge", "outputs", "tags")
  end

  test "image references use the repository name in lowercase" do
    Dir.mktmpdir do |dir|
      output = File.join(dir, "output")
      File.write(output, "")
      env = { "REGISTRY" => "ghcr.io", "GITHUB_REPOSITORY" => "TritonNETLabs/TritonFinance", "GITHUB_OUTPUT" => output }
      success, error = run_step(dir, "prepare", "image", env)
      assert success, error
      assert_equal "name=ghcr.io/tritonnetlabs/tritonfinance\n", File.read(output)
    end

    push = workflow.fetch("jobs").fetch("build").fetch("steps").find { |step| step["id"] == "build" }.fetch("with")
    %w[cache-from cache-to outputs].each { |key| assert_includes push.fetch(key), "${{ needs.prepare.outputs.image }}" }
  end

  test "Docker Hub copies every image tag, and skips without its secrets" do
    Dir.mktmpdir do |dir|
      output = File.join(dir, "output")
      { "" => "docker.io/tritonnetlabs/tritonfinance", "someone/triton-finance" => "docker.io/someone/triton-finance" }.each do |configured, expected|
        File.write(output, "")
        success, error = run_step(dir, "dockerhub", "image",
          "GITHUB_REPOSITORY" => "TritonNETLabs/TritonFinance", "DOCKERHUB_IMAGE" => configured, "GITHUB_OUTPUT" => output)
        assert success, error
        assert_equal "name=#{expected}\n", File.read(output)
      end
      [ "Someone/Name", "no-namespace", "a/b/c" ].each do |configured|
        assert_not run_step(dir, "dockerhub", "image", "GITHUB_REPOSITORY" => "x/y", "DOCKERHUB_IMAGE" => configured, "GITHUB_OUTPUT" => output).first, configured
      end
      [ [ "user", "token", "enabled=true" ], [ "user", "", "enabled=false" ], [ "", "", "enabled=false" ] ].each do |username, token, expected|
        File.write(output, "")
        assert run_step(dir, "dockerhub", "credentials", "DOCKERHUB_USERNAME" => username, "DOCKERHUB_TOKEN" => token, "GITHUB_OUTPUT" => output).first
        assert_equal "#{expected}\n", File.read(output)
      end
    end

    copy = job_step("dockerhub", "Copy the image tags to Docker Hub").fetch("env")
    assert_equal "${{ needs.merge.outputs.tags }}", copy.fetch("TAGS")
    assert_equal "${{ needs.prepare.outputs.image }}:${{ needs.prepare.outputs.version }}", copy.fetch("SOURCE")
    assert_not_includes workflow.dig("jobs", "release", "needs"), "dockerhub"
  end

  test "every release artifact receives the resolved version" do
    version = "${{ needs.prepare.outputs.version }}"
    jobs = workflow.fetch("jobs")
    assert_equal({ "chart_version" => version, "app_version" => version, "update_gh_pages" => true }, jobs.dig("helm", "with"))
    assert_equal({ "app_version" => version }, jobs.dig("mobile", "with"))
    assert_equal({ "version" => version }, jobs.dig("desktop", "with"))
    assert_equal({ "app_version" => version }, jobs.dig("testflight", "with"))

    metadata = job_step("build", "Extract metadata for Docker").fetch("with")
    assert_equal "latest=false", metadata.fetch("flavor")
    assert_equal "type=raw,value=#{version}", metadata.fetch("tags")
    assert_includes metadata.fetch("labels"), "org.opencontainers.image.version=#{version}"

    published = job_step("release", "Create GitHub Release").fetch("with")
    assert_equal "v#{version}", published.fetch("tag_name")
    assert_equal "v#{version}", published.fetch("name")
    assert_equal false, published.fetch("prerelease")
    %w[mobile desktop helm].each { |job| assert_includes jobs.dig("release", "needs"), job }
  end

  test "pushes to main trigger releases one at a time" do
    triggers = workflow.fetch(true)
    assert_equal [ "main" ], triggers.dig("push", "branches")
    assert_not triggers.fetch("push").key?("tags")
    assert_not triggers.key?("schedule")
    assert_equal({ "group" => "release", "cancel-in-progress" => false }, workflow.fetch("concurrency"))
    assert_equal "needs.prepare.outputs.release == 'true'", workflow.dig("jobs", "ci", "if")
    assert_match(/\A(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\z/, workflow.dig("env", "VERSION_SERIES"))
  end

  test "the release version is embedded without a tracked file" do
    Dir.mktmpdir do |dir|
      assert_not File.exist?(File.join(dir, ".triton-finance-version"))
      assert run_step(dir, "build", "version_file", "VERSION" => "1.0.3").first
      assert_equal "1.0.3\n", File.read(File.join(dir, ".triton-finance-version"))
    end
  end

  test "chart-only release requires an existing image instead of development defaults" do
    with_repo do |dir|
      FileUtils.mkdir_p(File.join(dir, "charts/triton-finance"))
      FileUtils.cp(Rails.root.join("charts/triton-finance/Chart.yaml"), File.join(dir, "charts/triton-finance/Chart.yaml"))
      script = YAML.load_file(Rails.root.join(".github/workflows/chart-release.yml"))
        .fetch("jobs").fetch("prepare_release").fetch("steps").find { |step| step["id"] == "tag" }.fetch("run")
      output_file = File.join(dir, "output")
      env = { "GITHUB_EVENT_NAME" => "push", "GITHUB_REF_NAME" => "chart-v1.0.4",
        "GITHUB_OUTPUT" => output_file, "APP_VERSION_INPUT" => "" }
      output, status = Open3.capture2e(env, "bash", "-c", script, chdir: dir)
      assert_not status.success?
      assert_includes output, "Select an existing immutable"
      env["APP_VERSION_INPUT"] = "1.0.3"
      output, status = Open3.capture2e(env, "bash", "-c", script, chdir: dir)
      assert status.success?, output
      assert_includes File.read(output_file), "app_version=1.0.3"
      assert_includes File.read(output_file), "chart_version=1.0.4"
    end
  end

  private
    def workflow
      @workflow ||= YAML.load_file(Rails.root.join(".github/workflows/publish.yml"))
    end

    def job_step(job, name)
      workflow.fetch("jobs").fetch(job).fetch("steps").find { |step| step["name"] == name }
    end

    def run_step(dir, job, id, env)
      script = workflow.fetch("jobs").fetch(job).fetch("steps").find { |step| step["id"] == id }.fetch("run")
      output, status = Open3.capture2e(env, "bash", "-c", script, chdir: dir)
      [ status.success?, output ]
    end

    def release(dir, series: "1.0", ref: "refs/heads/main", push_main: true, extra_env: {})
      git!(dir, "push", "--quiet", "--force", "origin", "HEAD:refs/heads/main") if push_main
      path = File.join(dir, "output")
      File.write(path, "")
      env = { "VERSION_SERIES" => series, "GITHUB_REF" => ref, "GITHUB_OUTPUT" => path }.merge(extra_env)
      success, output = run_step(dir, "prepare", "release", env)
      [ success, File.read(path), output ]
    end

    def release!(dir, **options)
      success, outputs, log = release(dir, **options)
      assert success, log
      assert_includes outputs, "release=true\n"
      assert_includes outputs, "commit=#{git!(dir, 'rev-parse', 'HEAD').strip}\n"
      outputs[/^version=(.*)$/, 1]
    end

    def image_tags(version, commit, refs)
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "gh"), "#!/bin/sh\nprintf '%s\\n' \"$REFS\"\n")
        File.chmod(0755, File.join(dir, "gh"))
        output = File.join(dir, "output")
        File.write(output, "")
        env = { "PATH" => "#{dir}:#{ENV.fetch('PATH')}", "REFS" => refs, "GITHUB_REPOSITORY" => "test/repo",
          "VERSION" => version, "COMMIT" => commit, "GITHUB_OUTPUT" => output }
        success, error = run_step(dir, "merge", "tags", env)
        assert success, error
        File.read(output).split("tags<<IMAGE_TAGS\n", 2).last.split("IMAGE_TAGS", 2).first.lines.map(&:strip)
      end
    end

    def remote_tags(remote)
      git!(remote, "tag", "--list").lines.map(&:strip).sort
    end

    def real_git
      @real_git ||= Open3.capture2("sh", "-c", "command -v git").first.strip
    end

    def with_remote
      with_repo do |dir|
        remote = File.join(dir, "remote.git")
        git!(dir, "init", "--bare", remote)
        git!(dir, "remote", "add", "origin", remote)
        yield dir, remote
      end
    end

    def with_repo
      Dir.mktmpdir do |dir|
        git!(dir, "init")
        git!(dir, "config", "user.email", "test@example.com")
        git!(dir, "config", "user.name", "Release Test")
        git!(dir, "commit", "--allow-empty", "-m", "candidate")
        yield dir
      end
    end

    def git!(dir, *args)
      output, status = Open3.capture2e("git", *args, chdir: dir)
      assert status.success?, output
      output
    end
end
