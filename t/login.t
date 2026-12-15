#!/usr/bin/env perl
use strict;
use warnings;
use Test::More;
use HTTP::Response;
use JSON::MaybeXS;
use WWW::Picnic;

# The login as it goes over the wire. The default user agent of the client is
# used, only the send is intercepted, so the headers are those LWP would put
# on the socket, the User-Agent included.
#
# The values follow the clients that are maintained today:
#   - python-picnic-api2 (codesalatdev/python-picnic-api, src/python_picnic_api2)
#     client.py: POST /user/login with { key, secret = md5_hex(password),
#     client_id = 30100 } and the headers x-picnic-agent / x-picnic-did,
#     x-picnic-agent pinned to "30100;1.206.1-#15408" (the comment there:
#     newer agents get /pages/ answers in a format the parsers do not handle);
#     session.py: User-Agent "okhttp/4.9.0"
#   - picnic-api (MRVDH/picnic-api, src/http-client.ts): User-Agent
#     "okhttp/4.9.0", the same login body, apiVersion 15

my $json = JSON::MaybeXS->new( utf8 => 1 );

sub wire_login {
  my ( %args ) = @_;
  my @sent;
  my $p = WWW::Picnic->new(
    user => 'someone@example.com', pass => 'testpassword', %args,
  );
  $p->http_agent->add_handler( request_send => sub {
    my ( $request ) = @_;
    push @sent, $request->clone;
    my $response = HTTP::Response->new( 200 );
    $response->header( 'X-Picnic-Auth' => 'token' );
    $response->content( $json->encode({ user_id => 'u1' }) );
    return $response;
  });
  $p->login;
  return ( $p, @sent );
}

my ( $p, $request ) = wire_login( country => 'nl' );

is( $request->method, 'POST', 'the login is a POST' );
is( $request->uri->as_string,
  'https://storefront-prod.nl.picnicinternational.com/api/15/user/login',
  'endpoint: the country host, api version 15, user/login' );
is_deeply( $json->decode( $request->content ),
  { key => 'someone@example.com', secret => 'e16b2ab8d12314bf4efbd6203906ea6c', client_id => 30100 },
  'body: key, md5 of the password, client id 30100' );
is( $request->header('User-Agent'), 'okhttp/4.9.0', 'User-Agent of the current app' );
is( $request->header('X-Picnic-Agent'), '30100;1.206.1-#15408', 'X-Picnic-Agent is sent at the login' );
is( $request->header('X-Picnic-Did'), $p->picnic_did, 'X-Picnic-Did is sent at the login' );
like( $request->header('X-Picnic-Did'), qr/\A[0-9A-F]{16}\z/, 'the device id is 16 upper case hex digits' );
is( $request->header('Accept'), 'application/json', 'Accept' );
is( $request->header('Content-Type'), 'application/json; charset=UTF-8', 'Content-Type' );
ok( !defined $request->header('X-Picnic-Auth'), 'no token goes with the login' );

done_testing;
