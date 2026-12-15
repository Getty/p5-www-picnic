#!/usr/bin/env perl
use strict;
use warnings;
use Test::More;
use IPC::Open3;
use Symbol qw( gensym );
use File::Temp qw( tempdir );
use File::Copy qw( copy );
use File::Spec;
use Cwd qw( getcwd );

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
  like( $out, qr/^Authenticated: yes$/m, 'login with the SMS code: authenticated after the code' );
  like( $err, qr/2FA verified successfully/, 'the code was verified' );
}

{
  # No code on STDIN (closed pipe, Ctrl-D): a clear message, no warning
  my ( $exit, $out, $err ) = picnic( '', 'login' );
  isnt( $exit, 0, 'no SMS code: exit is not 0' );
  unlike( $err, qr/uninitialized/, 'no SMS code: no perl warning' );
  like( $err, qr/No 2FA code/, 'no SMS code: the message says what is missing' );
}

# picnic-de and picnic-nl hand over to the picnic next to them, also when the
# directory has a space in its name and no argument is given (a one-string
# exec goes through the shell).
for my $wrapper ( qw( picnic-de picnic-nl ) ) {
  my ( $country ) = $wrapper =~ /-(\w+)\z/;
  my $root = getcwd;
  my $dir = File::Spec->catdir( tempdir( CLEANUP => 1 ), 'a dir with spaces' );
  mkdir $dir or die "cannot create $dir: $!";
  copy( File::Spec->catfile( $root, 'bin', $wrapper ), File::Spec->catfile( $dir, $wrapper ) ) or die $!;
  my $stub = File::Spec->catfile( $dir, 'picnic' );
  open my $fh, '>', $stub or die "cannot write $stub: $!";
  print {$fh} "#!$^X\nprint join(' ', \$ENV{PICNIC_LANG}, \$ENV{PICNIC_COUNTRY}, \@ARGV), qq{\\n};\n";
  close $fh;
  chmod 0755, $stub, File::Spec->catfile( $dir, $wrapper );
  local $ENV{PICNIC_LANG};
  local $ENV{PICNIC_COUNTRY};
  for my $args ( [], [ 'slots', '--raw' ] ) {
    my $name = $wrapper.' with '.( @$args ? 'arguments' : 'no argument' );
    open my $out, '-|', $^X, File::Spec->catfile( $dir, $wrapper ), @$args or die "cannot run $wrapper: $!";
    my $line = do { local $/; scalar <$out> } // '';
    close $out;
    is( $line, join( ' ', $country, $country, @$args )."\n", $name.': language, country and arguments reach picnic' );
  }
}

done_testing;
