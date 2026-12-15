#!/usr/bin/env perl
use strict;
use warnings;
use Test::More;
use IPC::Open3;
use Symbol qw( gensym );

# bin/picnic as a process, against the MockUA: no request leaves the machine.

sub picnic {
  my ( $stdin, @args ) = @_;
  my ( $in, $out, $err ) = ( undef, undef, gensym );
  my $pid = open3( $in, $out, $err, $^X, '-Ilib', '-It/lib',
    '-MWWW::Picnic::CliMock', 'bin/picnic', @args );
  print {$in} $stdin;
  close $in;
  my $stdout = do { local $/; scalar <$out> };
  my $stderr = do { local $/; scalar <$err> };
  waitpid $pid, 0;
  return ( $? >> 8, $stdout // '', $stderr // '' );
}

local $ENV{PICNIC_USER} = 'someone@example.com';
local $ENV{PICNIC_PASS} = 'secret';

{
  my ( $exit, $out, $err ) = picnic( "123456\n", 'login' );
  is( $exit, 0, 'login with the SMS code: exit 0' ) or diag $err;
  like( $out, qr/Logged in successfully/, 'login with the SMS code: reported' );
  like( $err, qr/2FA verified successfully/, 'the code was verified' );
}

{
  # No code on STDIN (closed pipe, Ctrl-D): a clear message, no warning
  my ( $exit, $out, $err ) = picnic( '', 'login' );
  isnt( $exit, 0, 'no SMS code: exit is not 0' );
  unlike( $err, qr/uninitialized/, 'no SMS code: no perl warning' );
  like( $err, qr/No 2FA code/, 'no SMS code: the message says what is missing' );
}

done_testing;
