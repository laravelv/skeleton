module main

import laravelv.laravel

// Deterministic validation fuzz: every rule is exercised with passing and
// failing inputs across a fixed corpus. The goal is regression coverage of
// rule interactions (nullable + required, confirmed, same/different).
fn test_validation_fuzz_corpus() {
	v := laravel.new_validator()
	good := {
		'name':   'Amina Diallo'
		'email':  'amina@example.com'
		'age':    '30'
		'active': 'true'
		'site':   'https://example.com'
		'role':   'admin'
		'pw':     's3cret!'
		'code':   'AB12'
	}
	rules := {
		'name':   'required|min:3|max:50'
		'email':  'required|email'
		'age':    'required|numeric'
		'active': 'boolean'
		'site':   'url'
		'role':   'in:admin,user,guest'
		'pw2':    'same:pw'
		'pw3':    'different:pw'
		'code':   'regex:^[A-Z]+[0-9]+$'
	}
	mut data := good.clone()
	data['pw2'] = 's3cret!'
	data['pw3'] = 'other'
	_ = v.validate(data, rules) or { panic(err) }

	// Each bad input must fail with a field-specific message.
	bad_cases := [
		{
			'field': 'email'
			'value': 'not-an-email'
		},
		{
			'field': 'age'
			'value': 'thirty'
		},
		{
			'field': 'active'
			'value': 'maybe'
		},
		{
			'field': 'site'
			'value': 'gopher://x'
		},
		{
			'field': 'role'
			'value': 'root'
		},
		{
			'field': 'code'
			'value': 'ab12'
		},
	]
	for tc in bad_cases {
		mut d := good.clone()
		d['pw2'] = 's3cret!'
		d['pw3'] = 'other'
		d[tc['field']] = tc['value']
		if _ := v.validate(d, rules) {
			assert false, 'expected failure for ${tc['field']}=${tc['value']}'
		} else {
			assert err.msg().contains(tc['field']), 'error should name ${tc['field']}'
		}
	}
	// confirmed + nullable interactions.
	_ = v.validate({
		'a': ''
	}, {
		'a': 'nullable|min:5'
	}) or { panic(err) }
	if _ := v.validate({
		'a': ''
	}, {
		'a': 'required'
	}) {
		assert false, 'empty required must fail'
	} else {
		assert true
	}
	_ = v.validate({
		'p':              'x'
		'p_confirmation': 'x'
	}, {
		'p': 'confirmed'
	}) or {
		panic(err)
	}
}
