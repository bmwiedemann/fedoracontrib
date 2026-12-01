# SPDX-License-Identifier: GPL-2.0-or-later
# shared by the perl scripts here: the paths (same defaults as lib.sh) and the readers for exceptions/
package fc;
use strict; use warnings;
use Cwd qw(abs_path);
use File::Basename qw(dirname);

our $top = dirname(dirname(abs_path(__FILE__)));
our $debiancontrib = $ENV{debiancontrib} // "$ENV{HOME}/git/debiancontrib";
our $cache = $ENV{cache} // "$top/cache";
our $suse = $ENV{suse} // "$debiancontrib/cache"; # suse-*.tsv from debiancontrib's indexsuse
our $out = $ENV{out} // "$top/out";
unshift @INC, "$debiancontrib/lib"; # tsv.pm, deb.pm: found by a "use tsv" after "use fc"

# lines FILE: the lines of $top/FILE that are neither empty nor # comments
sub lines($) {
    my $f = "$top/$_[0]";
    open(my $h, '<', $f) or die "$f: $!\n";
    return map { chomp; $_ } grep { !/^#/ && /\S/ } <$h>;
}

# pairs FILE: its KEY<TAB>VALUE lines as (KEY => VALUE, ...) in file order; each KEY only once
sub pairs($) {
    my ($file) = @_; my %seen;
    return map {
        my ($k, $v, @x) = split /\t/;
        die "$file: need KEY<TAB>VALUE: $_\n" if !defined $v || !length $v || @x;
        die "$file: $k is listed twice\n" if $seen{$k}++;
        ($k => $v)
    } lines($file);
}
1;
