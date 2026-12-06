#!/usr/bin/env perl
use strict;
use warnings;
use Digest::SHA qw(sha256_hex);
use Getopt::Long qw(GetOptions);
Getopt::Long::Configure(qw(no_auto_abbrev no_ignore_case));
my ($id,$group,$quota,$keep,$seed)=('', '', '', '', 'sample-v1');
sub fail { print STDERR "error: $_[0]\n"; exit 2 }
GetOptions('id=s'=>\$id,'group=s'=>\$group,'quota=s'=>\$quota,'keep=s'=>\$keep,'seed=s'=>\$seed)
  or fail('invalid options');
@ARGV == 1 && length($id) && length($group) && length($keep) && $quota =~ /\A[1-9][0-9]{0,5}\z/
  or fail('usage: perl sample.pl --id COL --group COL --quota N --keep COL,COL [--seed WORD] FILE.tsv');
open my $fh, '<:raw', $ARGV[0] or fail("cannot read input: $!");
sub split_line {
    my ($line)=@_; $line =~ s/\r?\n\z//;
    fail('embedded control character') if $line =~ /[\x00-\x08\x0a-\x1f\x7f]/;
    return split /\t/, $line, -1;
}
my $first=<$fh>;
defined $first or fail('empty input');
my @header=split_line($first);
my %columns;
for my $i (0..$#header) {
    my $name=$header[$i];
    $name =~ /\A[A-Za-z_][A-Za-z0-9_-]*\z/ or fail('invalid column name');
    exists $columns{$name} and fail('duplicate column name');
    $columns{$name}=$i;
}
my @fields=split /,/, $keep, -1;
my %projected;
for ($id,$group,@fields) { exists $columns{$_} or fail('unknown column requested') }
for (@fields) { $projected{$_}++ and fail('duplicate projected column') }
my @positions=map {$columns{$_}} @fields;
my (%seen,%groups);
my $line_number=1;
while (my $line=<$fh>) {
    ++$line_number;
    my @cells=split_line($line);
    @cells==@header or fail("wrong column count on line $line_number");
    my ($row_id,$stratum)=@cells[@columns{$id,$group}];
    length($row_id) && length($stratum) or fail("empty ID or group on line $line_number");
    $seen{$row_id}++ and fail("duplicate ID on line $line_number");
    my $hash=sha256_hex(join '', map {length($_).':'.$_} ($seed,$stratum,$row_id));
    push @{$groups{$stratum}}, [$hash,$row_id,join("\t",@cells[@positions])];
}
close $fh or fail('read failed');
binmode STDOUT, ':raw';
print join("\t",@fields),"\n";
for my $stratum (sort keys %groups) {
    my @ranked=sort {$a->[0] cmp $b->[0] || $a->[1] cmp $b->[1]} @{$groups{$stratum}};
    splice @ranked,$quota if @ranked>$quota;
    print $_->[2],"\n" for @ranked;
}
