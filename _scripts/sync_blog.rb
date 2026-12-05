# _scripts/sync_blog.rb
# Remplace _scripts/sync_projects.rb.

require "base64"
require "date"
require "json"
require "net/http"
require "tempfile"

LOGIN = "mitsuakki"
TOKEN = ENV.fetch("GITHUB_TOKEN", ENV.fetch("GH_TOKEN", ""))
KERNEL = "#{LOGIN}/baremetal-kernel"
ROOT = File.expand_path("..", __dir__)
POSTS = File.join(ROOT, "_posts")
PINS = File.join(ROOT, "_data", "pinned_repos.json")

PIN_QUERY = <<~GRAPHQL
  query($login: String!) {
    user(login: $login) {
      pinnedItems(first: 6, types: [REPOSITORY]) {
        nodes {
          ... on Repository {
            name
            url
            description
            isPrivate
          }
        }
      }
    }
  }
GRAPHQL

def github_json(path, params: {}, payload: nil)
  uri = URI("https://api.github.com#{path}")
  uri.query = URI.encode_www_form(params) unless params.empty?
  request_class = payload ? Net::HTTP::Post : Net::HTTP::Get
  request = request_class.new(uri)
  request["Accept"] = "application/vnd.github+json"
  request["User-Agent"] = "mitsuakki-blog"
  request["Authorization"] = "Bearer #{TOKEN}" unless TOKEN.empty?

  if payload
    request["Content-Type"] = "application/json"
    request.body = JSON.generate(payload)
  end

  response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 20) do |http|
    http.request(request)
  end
  raise "GitHub HTTP #{response.code} for #{path}" unless response.is_a?(Net::HTTPSuccess)

  JSON.parse(response.body)
end

def write_output(path, content)
  return if File.file?(path) && File.read(path) == content

  directory = File.dirname(path)
  FileUtils.mkdir_p(directory)

  Tempfile.create("blog-sync", directory) do |file|
    file.write(content)
    file.close
    File.rename(file.path, path)
  end
end

def sync_pins
  return if TOKEN.empty?

  result = github_json("/graphql", payload: {
    query: PIN_QUERY,
    variables: { login: LOGIN }
  })
  repos = result.dig("data", "user", "pinnedItems", "nodes")
  raise "GitHub did not return pinned repositories" if result["errors"] || !repos.is_a?(Array)

  public_repos = repos
    .select { |repo| repo && repo["isPrivate"] == false }
    .map { |repo| repo.slice("name", "url", "description") }

  write_output(PINS, JSON.pretty_generate(public_repos) + "\n")
end

def sync_milestones
  entries = github_json("/repos/#{KERNEL}/contents/milestones", params: { ref: "main" })
  entries.each do |entry|
    name = entry.fetch("name")
    next unless entry["type"] == "file" && name.match?(/\A[A-Za-z0-9][A-Za-z0-9_-]*\.md\z/)
    next if name.casecmp?("README.md")

    stem = File.basename(name, ".md")
    slug = stem.downcase.tr("_", "-")
    dated = /\A(\d{4}-\d{2}-\d{2})-/
    suffix = /#{Regexp.escape(slug)}\.md\z/i
    filenames = Dir.children(POSTS)
    next if filenames.any? { |filename| filename.match?(/#{dated}x86-kernel-#{suffix}/i) }

    existing = filenames.find { |filename| filename.match?(/#{dated}kernel-#{suffix}/i) }
    path = entry.fetch("path")
    date = if existing
             existing[dated, 1]
           else
             commits = github_json("/repos/#{KERNEL}/commits", params: { sha: "main", path: path, per_page: 1 })
             Date.iso8601(commits.first.fetch("commit").fetch("committer").fetch("date")).iso8601
           end

    file = github_json("/repos/#{KERNEL}/contents/#{path}", params: { ref: "main" })
    body = Base64.decode64(file.fetch("content")).force_encoding(Encoding::UTF_8)
    body = body.gsub(/\*\*Status:\*\*[\s\S]*?(?=\n---|\n##|\n\*\*|$)/, "").strip
    title = "[baremetal-kernel] #{stem.tr('-_', ' ').gsub(/\b\w/, &:upcase)}"

    post = <<~MARKDOWN
      ---
      layout: post
      title: #{JSON.generate(title)}
      tags: [x86-kernel, milestone, kernel, osdev]
      repo: #{KERNEL}
      lang: en
      date: #{date}
      permalink: /kernel-#{slug}/
      ---

      _Milestone from [baremetal-kernel](https://github.com/#{KERNEL})._

      #{body}
    MARKDOWN

    write_output(File.join(POSTS, existing || "#{date}-kernel-#{slug}.md"), post)
  end
end

[:sync_milestones, :sync_pins].each do |sync|
  begin
    send(sync)
  rescue RuntimeError, IOError, SystemCallError, Timeout::Error, SocketError, OpenSSL::SSL::SSLError, JSON::ParserError => error
    warn "#{sync}: #{error.message}"
  end
end
