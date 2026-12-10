// Cursor smear: when the cursor jumps, a short trail slides from the old
// position to the new one, then fades out.
//
// Ghostty gives the cursor as iCurrentCursor / iPreviousCursor:
// xy = top-left corner (y grows upward, like fragCoord), zw = width, height.

const float DURATION      = 0.25;  // seconds the trail takes to catch up
const float OPACITY       = 0.6;  // trail opacity at its densest
const float MIN_DISTANCE  = 1.5;  // in cursor widths; shorter moves (typing) leave no trail
const float GLOW_RADIUS   = 6.0;  // pixels the glow spreads beyond the trail's edge
const float GLOW_STRENGTH = 0.35; // glow opacity right at the trail's edge

float sdBox(vec2 p, vec2 halfSize) {
    vec2 d = abs(p) - halfSize;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

vec2 cursorCenter(vec4 c) {
    return vec2(c.x + c.z * 0.5, c.y - c.w * 0.5);
}

float easeOutCubic(float t) {
    return 1.0 - pow(1.0 - t, 3.0);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    fragColor = texture(iChannel0, fragCoord / iResolution.xy);

    if (iFocus == 0 || iCursorVisible.x == 0.0) return;

    float progress = clamp((iTime - iTimeCursorChange) / DURATION, 0.0, 1.0);
    if (progress >= 1.0) return;

    vec2 current  = cursorCenter(iCurrentCursor);
    vec2 previous = cursorCenter(iPreviousCursor);
    if (length(current - previous) < MIN_DISTANCE * iCurrentCursor.z) return;

    vec2 halfSize = iCurrentCursor.zw * 0.5;

    // Leave the cursor itself to the terminal.
    if (sdBox(fragCoord - current, halfSize) <= 0.0) return;

    // The tail eases from the previous position toward the current one.
    vec2 tail = mix(previous, current, easeOutCubic(progress));
    vec2 segment = current - tail;

    // Nearest point on the tail→cursor segment, and the cursor box swept along it,
    // narrowing toward the tail.
    float t = clamp(dot(fragCoord - tail, segment) / max(dot(segment, segment), 1e-4), 0.0, 1.0);
    float d = sdBox(fragCoord - (tail + t * segment), halfSize * mix(0.6, 1.0, t));

    float coverage = 1.0 - smoothstep(-1.0, 1.0, d);
    // Soft halo that fades with the distance outside the trail.
    float glow = exp(-max(d, 0.0) / GLOW_RADIUS) * GLOW_STRENGTH * (1.0 - coverage);
    float alpha = (coverage * OPACITY + glow) * (1.0 - progress) * mix(0.3, 1.0, t);

    fragColor.rgb = mix(fragColor.rgb, iCurrentCursorColor.rgb, alpha);
}
