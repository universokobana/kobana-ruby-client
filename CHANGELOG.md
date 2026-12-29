## [Unreleased]

- Fix the HTTP connection keeping the first configuration: changing the token (or environment, API version, custom headers, timeouts) with `Kobana.configure` or `client.configure` after the first request had no effect on the token sent, so a request could go out with the token of another account. The connection is now rebuilt when the configuration changes.
- Fix memory leak: every `Kobana::Client` used to stay in memory forever, together with its HTTP connection and TLS certificate store. Client-bound resource classes are now cached on the client itself and released with it.
- Add configurable HTTP timeouts (`config.open_timeout` / `config.timeout`, in seconds, passed to Faraday). Default `nil` (no timeout) keeps existing behavior; set them to fail fast instead of blocking when the API is slow.
- Add debug option

## [0.1.0] - 2023-10-27

- Initial release
