#!/usr/bin/env python3
"""Network smoke check using a fixed public word, never user input or history."""
import json
import urllib.parse
import urllib.request

query = urllib.parse.urlencode({'langpair': 'ja-Hira|ja', 'text': 'あんどろいど'})
url = 'https://www.google.com/transliterate?' + query
class NoRedirects(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None
try:
    request = urllib.request.Request(url, headers={'Accept': 'application/json'})
    with urllib.request.build_opener(NoRedirects()).open(request, timeout=8) as response:
        data = response.read(262145)
        if response.status != 200 or len(data) > 262144:
            raise ValueError('Unexpected status or response size')
        values = json.loads(data)
        assert isinstance(values, list) and values
        assert ''.join(segment[0] for segment in values) == 'あんどろいど'
        assert all(isinstance(segment[1], list) for segment in values)
        count = sum(len(segment[1]) for segment in values)
        print(f'GOOGLE_SERVICE_PROBE_PASS: HTTPS 200; {len(values)} segment(s); {count} returned choices for fixed sample')
except Exception as error:
    # An outage must not be disguised as a passed live test, and must not break
    # offline Mozc or force authentication/redirects. Preserve the exact outcome.
    print(f'GOOGLE_SERVICE_PROBE_UNAVAILABLE: {type(error).__name__}: {error}')
