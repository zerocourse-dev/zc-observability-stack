# frozen_string_literal: true

require "net/http"
require "uri"

# Boots the CheckoutApp under Puma on a fixed port so both the specs and
# Prometheus (scraping over HTTP) can reach it. Started once for the whole
# suite, torn down at the end.
module AppServer
  PORT = 9394
  BASE = "http://127.0.0.1:#{PORT}"

  module_function

  def start!
    return if @pid

    root = File.expand_path("../..", __dir__)
    require "fileutils"
    FileUtils.mkdir_p(File.join(root, "tmp"))
    @pid = spawn(
      "bundle", "exec", "puma", "-p", PORT.to_s, "-e", "production",
      "config.ru",
      chdir: root,
      out: File.join(root, "tmp", "puma.log"),
      err: File.join(root, "tmp", "puma.log")
    )
    wait_until_up
  end

  def stop!
    return unless @pid

    Process.kill("TERM", @pid)
    Process.wait(@pid)
  rescue Errno::ESRCH, Errno::ECHILD
    # already gone
  ensure
    @pid = nil
  end

  def wait_until_up(timeout: 30)
    deadline = monotonic + timeout
    loop do
      begin
        return if get("/up").code == "200"
      rescue StandardError
        # not up yet
      end
      raise "app server did not start within #{timeout}s" if monotonic > deadline

      sleep 0.3
    end
  end

  def get(path)
    Net::HTTP.get_response(URI("#{BASE}#{path}"))
  end

  def post(path, form = {})
    uri = URI("#{BASE}#{path}")
    Net::HTTP.post_form(uri, form)
  end

  def monotonic
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end
end
