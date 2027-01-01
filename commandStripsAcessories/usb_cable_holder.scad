// USB cable holder: hangs USB-A and USB-C cables by their plugs, on one medium Command strip.
// Each slot takes either plug. USB-C drops into the deep pit, USB-A rests on the ramp above it.
//
// Print standing up, as modelled: 0.2 mm layers, 2 walls, 15% infill, no supports. Lightly sand
// the back before you stick it on. Not load tested. To remove it, pull the strip's tab straight down.
//
// Starting point: the USB-C cable racks at printables.com/model/1192538 and /389913 (own geometry).
// Designed with Claude. This revision has not been test printed yet.
//
// Axes: x along the wall, z up, wall at y = 0, front towards -y.

/* [Holder] */
// Number of cables. More than 6 puts a lot of leverage on one strip
pits = 6; // [1:8]
// Turn off, with pits = 1, to print a quick fit test
backing = true;

/* [USB-C pit] */
// Largest standard plug body is 12.35 x 6.5
c_w = 13;
c_d = 7.2;
c_h = 8;

/* [USB-A pit] */
// For plug bodies up to about 16 x 8
a_w = 16.6;
a_d = 8.3;
// Depth above the ramp
a_h = 7;

/* [Cable slot] */
// Wider fits thicker cables, but slim USB-C plugs can then turn and drop through
slot_w = 6;
// Curve at the top corners of each slot
top_r = 4;
// Rounding on the upright edges. Keep it under half of wall_t
edge_r = 0.5;

/* [Walls] */
back_t = 2;
front_t = 1.3;
// Between the pits
wall_t = 1.2;
floor_t = 2;
// Ramp angle from flat
ramp = 45;

/* [Strip backing] */
// The strip is 19 x 70, and about 12 of its length is the pull tab
strip_w = 21;
strip_h = 60;
// Curve that joins the backing to the bar
flare_w = 14;
flare_h = 20;

/* [Hidden] */
$fn = 64;
e = 0.01;

pitch  = a_w + wall_t;
width  = pits * pitch + wall_t;
ramp_z = floor_t + c_h;                          // top of the USB-C pit
a_z    = ramp_z + (a_w - c_w) / 2 * tan(ramp);   // bottom of the USB-A pit
bar_h  = a_z + a_h;
front  = back_t + a_d + front_t;
a_y    = -(back_t + a_d / 2);                    // middle of the USB-A pit
c_y    = -(back_t + 0.8 + c_d / 2);              // middle of the USB-C pit
pit_x  = [for (i = [0 : pits - 1]) (i - (pits - 1) / 2) * pitch];

assert(c_w < a_w, "The USB-C pit must be narrower than the USB-A pit");
assert(-c_y + c_d / 2 <= back_t + a_d, "The USB-C pit must sit within the USB-A pit: reduce c_d or raise a_d");
assert(slot_w < c_w, "The cable slot must be narrower than the USB-C pit");
assert(slot_w / 2 + top_r <= a_w / 2, "top_r is too big: it would cut into the walls between the pits");
assert(edge_r < min(wall_t, front_t) / 2, "edge_r must be under half of wall_t and front_t");

module rrect(w, d, r) {
    offset(r) square([w - 2 * r, d - 2 * r], center = true);
}

module a_shape() { translate([0, a_y]) rrect(a_w, a_d, 1.2); }
module c_shape() { translate([0, c_y]) rrect(c_w, c_d, 2.8); }

module slot_shape() {
    translate([0, c_y]) circle(d = slot_w);
    translate([-slot_w / 2, -front - 1]) square([slot_w, front + 1 + c_y]);
}

// One level of the bar, seen from above, with the children cut out at each pit.
// The offset pair rounds the outside corners.
module level() {
    offset(edge_r) offset(-edge_r) difference() {
        translate([-width / 2, -front]) square([width, front]);
        for (x = pit_x) translate([x, 0]) children();
    }
}

module ramp_cut() {
    hull() {
        translate([0, 0, ramp_z - e]) linear_extrude(e) c_shape();
        translate([0, 0, a_z]) linear_extrude(e) a_shape();
    }
}

// Seen from the front: the slot, curving outwards at the top
module entry_shape() {
    difference() {
        translate([-slot_w / 2 - top_r, bar_h - top_r]) square([slot_w + 2 * top_r, top_r + 1]);
        for (s = [-1, 1]) translate([s * (slot_w / 2 + top_r), bar_h - top_r]) circle(top_r);
    }
}

module entry_cut() {
    translate([0, a_y, 0]) rotate([90, 0, 0]) linear_extrude(front) entry_shape();
}

module bar() {
    difference() {
        union() {
            linear_extrude(floor_t) level() slot_shape();
            translate([0, 0, floor_t]) linear_extrude(ramp_z - floor_t) level() { slot_shape(); c_shape(); }
            translate([0, 0, ramp_z]) linear_extrude(a_z - ramp_z) level() { slot_shape(); c_shape(); }
            translate([0, 0, a_z]) linear_extrude(a_h) level() { slot_shape(); a_shape(); }
            // keeps the back square where it meets the wall
            translate([-width / 2, -back_t, 0]) cube([width, back_t, bar_h]);
        }
        for (x = pit_x) translate([x, 0, 0]) { ramp_cut(); entry_cut(); }
    }
}

// Seen from the front
module backing_shape() {
    r = (pow(flare_w, 2) + pow(flare_h, 2)) / (2 * flare_w);
    translate([-strip_w / 2, 0]) square([strip_w, strip_h - 2]);
    translate([0, strip_h - 4]) rrect(strip_w, 8, 2);
    difference() {
        translate([-strip_w / 2 - flare_w, bar_h - 1]) square([strip_w + 2 * flare_w, flare_h + 1]);
        for (s = [-1, 1]) translate([s * (strip_w / 2 + r), bar_h + flare_h]) circle(r, $fn = 180);
    }
}

bar();
if (backing) rotate([90, 0, 0]) linear_extrude(back_t) backing_shape();
