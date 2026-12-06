#!/usr/bin/perl
# Usage: perl tools/floor_kit/wire_kit.pl <style.tres> <kit> [floor_m=4] [wall_m=10] [parallax=0.025] [detail=0.5]
# (paved kits: floor_m = the kit sheet_metres, wall_m = its wall_metres)
# Points a MapTileset style at a baked floor kit (floor/patch/wall sheets,
# heights, detail normal), resets tints, and drops texture ext_resources
# that nothing references any more.
use strict; use warnings;
my ($file, $kit, $fm, $wm, $par, $det) = @ARGV;
$fm //= "4.0"; $wm //= "10.0"; $par //= "0.025"; $det //= "0.5";
local $/; open my $fh, '<', $file or die; my $s = <$fh>; close $fh;
$s =~ s/\r\n/\n/g;
my $dir = "res://assets/textures/floor_kit/$kit";
my @ext = (
  [kit_fa => "floor_albedo"], [kit_fn => "floor_normal"], [kit_fo => "floor_orm"], [kit_fh => "floor_height"],
  [kit_pa => "patch_albedo"], [kit_pn => "patch_normal"], [kit_po => "patch_orm"],
  [kit_wa => "wall_albedo"], [kit_wn => "wall_normal"], [kit_wo => "wall_orm"], [kit_wh => "wall_height"],
  [kit_dn => "detail_normal"],
);
die "already wired" if $s =~ /id="kit_fa"/;
my $lines = join "", map { qq{[ext_resource type="Texture2D" path="$dir/$_->[1].png" id="$_->[0]"]\n} } @ext;
$s =~ s/(\[ext_resource type="Script"[^\n]*MapTileset\.gd[^\n]*\n)/$1$lines/ or die "no script line";
my ($head, $res) = split /^\[resource\]\n/m, $s, 2;
die "no resource" unless defined $res;
$res =~ s/^(?:floor|patch|wall)_(?:albedo|normal|orm|tint|seamless|sheet_metres|height_map)\s*=[^\n]*\n//mg;
$res =~ s/^(?:floor_height|parallax_depth|detail_normal|detail_strength|ground_desaturate)\s*=[^\n]*\n//mg;
my $block = <<"EOT";
floor_albedo = ExtResource("kit_fa")
floor_normal = ExtResource("kit_fn")
floor_orm = ExtResource("kit_fo")
floor_seamless = true
floor_sheet_metres = $fm
floor_height = ExtResource("kit_fh")
patch_albedo = ExtResource("kit_pa")
patch_normal = ExtResource("kit_pn")
patch_orm = ExtResource("kit_po")
patch_seamless = true
patch_sheet_metres = 4.0
floor_tint = Color(1, 1, 1, 1)
wall_albedo = ExtResource("kit_wa")
wall_normal = ExtResource("kit_wn")
wall_orm = ExtResource("kit_wo")
wall_seamless = true
wall_sheet_metres = $wm
wall_height_map = ExtResource("kit_wh")
parallax_depth = $par
detail_normal = ExtResource("kit_dn")
detail_strength = $det
wall_tint = Color(1, 1, 1, 1)
EOT
$res =~ s/^(family\s*=[^\n]*\n)/$1$block/m or die "no family line";
$s = $head . "[resource]\n" . $res;
# Drop Texture2D ext_resources nothing references now.
$s =~ s/^\[ext_resource type="Texture2D"[^\n]*id="([^"]+)"\]\n/ (index($s, qq{ExtResource("$1")}) >= 0) ? $& : "" /mge;
my $n = () = $s =~ /^\[(?:ext|sub)_resource /mg;
$s =~ s/load_steps=\d+/"load_steps=" . ($n + 1)/e;
open $fh, '>', $file or die; print $fh $s; close $fh;
print "$file -> $kit\n";
