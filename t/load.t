#!/usr/bin/env perl
use strict;
use warnings;
use Test::More;

my @modules = qw(
  WWW::Picnic
  WWW::Picnic::Error
  WWW::Picnic::Result
  WWW::Picnic::Result::Article
  WWW::Picnic::Result::Cart
  WWW::Picnic::Result::Categories
  WWW::Picnic::Result::DeliverySlot
  WWW::Picnic::Result::DeliverySlots
  WWW::Picnic::Result::Login
  WWW::Picnic::Result::Search
  WWW::Picnic::Result::SearchResult
  WWW::Picnic::Result::Suggestions
  WWW::Picnic::Result::User
);

for (@modules) {
  use_ok($_);
}

# A class carries its methods and nothing it imported: croak, md5_hex and
# the like are not methods of the client.
for my $module (@modules) {
  my @leaked = grep { $module->can($_) } qw( croak md5_hex uri_escape_utf8 encode_json decode_json );
  is_deeply( \@leaked, [], "$module exports nothing into the class" );
}

done_testing;
