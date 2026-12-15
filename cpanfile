requires 'HTTP::Message';
requires 'JSON::MaybeXS';
requires 'LWP::Protocol::https';
requires 'LWP::UserAgent';
requires 'Moo';
requires 'namespace::clean';
requires 'perl', '5.010';
requires 'URI';

on test => sub {
  requires 'Test::More', '0.94';
};
