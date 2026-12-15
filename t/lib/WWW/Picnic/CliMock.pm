package WWW::Picnic::CliMock;
# Load with -MWWW::Picnic::CliMock to run bin/picnic against the MockUA:
# the client of the program gets the fake user agent, no request leaves the
# machine.

use strict;
use warnings;
use WWW::Picnic;
use WWW::Picnic::MockUA;

my $ua = WWW::Picnic::MockUA->new;
$ua->add_response('user/login', WWW::Picnic::MockUA::sample_login_2fa_response(),
  headers => { 'X-Picnic-Auth' => 'pending-token' });
$ua->add_response('user/2fa/generate', {});
$ua->add_response('user/2fa/verify', {}, headers => { 'X-Picnic-Auth' => 'final-token' });

{
  no warnings 'redefine';
  *WWW::Picnic::http_agent = sub { $ua };
}

1;
