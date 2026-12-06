use strict;
use warnings;
use Test::More;
use File::Temp qw(tempfile);
use IPC::Open3;
use Symbol qw(gensym);
sub put {
 my ($fh,$path)=tempfile(UNLINK=>1);
 print {$fh} @_;
 close $fh;
 return $path;
}
sub run {
 my ($path,@args)=@_;
 my $err=gensym;
 my $pid=open3(undef,my $out,$err,$^X,'sample.pl','--id','id','--group','region','--quota','2','--keep','id,region,result',@args,$path);
 my ($body,$errors); {local $/; $body=<$out>//''; $errors=<$err>//'';}
 waitpid($pid,0);
 return ($?>>8,$body,$errors);
}
open my $src,'<','examples/jobs.tsv' or die $!;
my ($head,@lines)=<$src>;close $src;
open my $expect,'<','examples/expected.tsv' or die $!;
my $gold=join '',<$expect>; close $expect;
my ($status,$result)=run('examples/jobs.tsv');
is $status,0,'demo succeeds';
is $result,$gold,'exact expected report';
unlike $result,qr/internal_note|omit-/,'unprojected data excluded';
my @data=split /\n/,$result; shift @data;
my %counts; $counts{(split /\t/)[1]}++ for @data;
is_deeply \%counts,{north=>2,south=>1,west=>2},'quota per stratum';
is((run(put($head,reverse @lines)))[1],$result,'reversed rows produce identical output');
is((run(put(map {s/\n/\r\n/r} ($head,@lines))))[1],$result,'CRLF has identical output');
is((run(put($head)))[1],"id\tregion\tresult\n",'header-only input');
my @duplicate=run(put($head,@lines,$lines[0]));
is $duplicate[0],2,'duplicate ID rejected';
is $duplicate[1],'','duplicate never emits partial fixture';
like $duplicate[2],qr/duplicate ID/,'duplicate diagnostic';
my @bad=run(put($head,@lines,"broken\trow\n"));
is $bad[0],2,'ragged row rejected';
is $bad[1],'','ragged row never emits partial output';
is((run('examples/jobs.tsv','--keep','id,unknown'))[0],2,'unknown projection rejected');
is((run('examples/jobs.tsv','--quota','0'))[0],2,'invalid quota rejected');
done_testing;
