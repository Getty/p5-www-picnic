#!/usr/bin/env perl
use strict;
use warnings;
use Test::More;
use WWW::Picnic;

# The country and the api version become part of the host and the path of
# every request, the session token goes along with them. A value must stay
# what it is meant to be: two letters, and a number.

my %new = ( user => 'someone@example.com', pass => 'secret' );

for my $country ( qw( de nl ), 'NL', 'De' ) {
  my $p = eval { WWW::Picnic->new( %new, country => $country ) };
  ok( $p, "country $country is accepted" ) or diag $@;
  next unless $p;
  is( $p->country, lc $country, "country $country is kept in lower case" );
  is( $p->api_endpoint,
    'https://storefront-prod.'.lc( $country ).'.picnicinternational.com/api/15',
    "the endpoint of $country" );
}

for my $country ( 'evil.example/', 'de/x', 'd', 'deu', '', 'd e', "de\n", 'd1', '../..' ) {
  my $p = eval { WWW::Picnic->new( %new, country => $country ) };
  (my $shown = $country) =~ s/\n/\\n/g;
  ok( !$p, 'country is refused: '.$shown );
  like( $@, qr/country/, 'the message names the country' ) unless $p;
}

for my $version ( 15, 16, 100 ) {
  ok( eval { WWW::Picnic->new( %new, api_version => $version ) }, "api version $version is accepted" );
}

for my $version ( 14, '15/../x', '15abc', '', 'x', '1.5e1', '-20', ' 16' ) {
  my $p = eval { WWW::Picnic->new( %new, api_version => $version ) };
  ok( !$p, 'api version is refused: '.$version );
}

done_testing;
