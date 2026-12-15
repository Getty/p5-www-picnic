#!/usr/bin/env perl
use strict;
use warnings;
use Test::More;
use File::Find;
use lib 't/lib';
use WWW::Picnic;
use WWW::Picnic::MockUA;

# The SYNOPSIS of a module is code a reader copies. The one of WWW::Picnic is
# run here against the MockUA, with the SMS code on STDIN; the others are
# compiled.

sub synopsis {
  my ( $file ) = @_;
  open my $fh, '<', $file or die "cannot read $file: $!";
  my $text = do { local $/; <$fh> };
  my ( $block ) = $text =~ /^=head1 SYNOPSIS\n(.*?)^=(?:head1|cut)/ms or return;
  return join '', grep { /^\s{4}/ } map { "$_\n" } split /\n/, $block;
}

# WWW::Picnic: run it
{
  my $code = synopsis('lib/WWW/Picnic.pm');
  ok( $code, 'WWW::Picnic has a SYNOPSIS' );

  my $mock = WWW::Picnic::MockUA->new;
  $mock->add_response('user/login', WWW::Picnic::MockUA::sample_login_2fa_response(),
    headers => { 'X-Picnic-Auth' => 'pending-token' });
  $mock->add_response('user/2fa/generate', {});
  $mock->add_response('user/2fa/verify', {}, headers => { 'X-Picnic-Auth' => 'final-token' });
  $mock->add_response('search-page-results', WWW::Picnic::MockUA::sample_search_response());
  $mock->add_response('cart/delivery_slots', WWW::Picnic::MockUA::sample_delivery_slots_response());
  $mock->add_response('cart$', WWW::Picnic::MockUA::sample_cart_response());

  $code =~ s/WWW::Picnic->new\(/WWW::Picnic->new(\n http_agent => \$main::ua,/;
  our $ua = $mock;
  my @warnings;
  local $SIG{__WARN__} = sub { push @warnings, @_ };
  my $stdout = '';
  my ( $ran, $error );
  {
    local *STDIN;
    open STDIN, '<', \"123456\n" or die $!;
    open my $out, '>', \$stdout or die $!;
    my $old = select $out;
    $ran = eval "package Synopsis::Main; use strict; use warnings; $code; 1";
    $error = $@;
    select $old;
  }
  ok( $ran, 'the SYNOPSIS of WWW::Picnic runs' ) or diag $error;
  is( scalar @warnings, 0, 'the SYNOPSIS runs without a warning' ) or diag @warnings;
  like( $stdout, qr/Enter SMS code/, 'the SYNOPSIS asks for the code' );
  my @paths = map { $_->uri->path } $mock->all_requests;
  s{^/api/15/}{} for @paths;
  is_deeply( \@paths,
    [ qw( user/login user/2fa/generate user/2fa/verify pages/search-page-results cart cart/delivery_slots ) ],
    'the SYNOPSIS makes the calls it shows' );
}

# every module: the SYNOPSIS compiles
my @files;
find( sub { push @files, $File::Find::name if /\.pm\z/ }, 'lib' );
for my $file ( sort @files ) {
  my $code = synopsis($file) or next;
  my $ok = eval "no strict; no warnings; use feature 'say'; sub { $code }; 1";
  ok( $ok, "the SYNOPSIS of $file compiles" ) or diag $@;
}

done_testing;
