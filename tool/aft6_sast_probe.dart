// AFT-6 CI probe only. Parsing the reserved example URI makes no network request.
Uri aft6Probe() => Uri.parse('http://example.invalid');
