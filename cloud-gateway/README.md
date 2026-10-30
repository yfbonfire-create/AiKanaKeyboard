# AiKana candidate gateway (prototype)

This is a **disabled-by-default** Cloudflare Worker endpoint. It accepts
`POST /candidates` with JSON `{"reading":"すごい"}` and returns
`{"candidates":[]}`. It deliberately does **not** call any AI service.

The iPhone keyboard remains offline. Do not enable RequestsOpenAccess or
connect this endpoint until the user has opted in and an authenticated,
rate-limited provider adapter is implemented. Never hard-code API secrets in
the app or commit them to GitHub. Do not log raw readings.

Potential architecture: iPhone keyboard -> HTTPS gateway -> AI provider ->
validated candidate list. Local conversion must remain usable offline.
Cloudflare Workers may have a free request allowance, but AI provider usage
can have separate charges.
