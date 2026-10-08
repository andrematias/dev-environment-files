void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    // 1. Map texture coordinates to capture the terminal interface
    vec2 uv = fragCoord / iResolution.xy;
    vec4 terminalContent = texture(iChannel0, uv);

    // 2. Generate the 20px grid mask
    float gridSize = 20.0;
    float thickness = 1.0;
    vec2 gridLines = step(gridSize - thickness, mod(fragCoord, vec2(gridSize)));
    float isGridPixel = max(gridLines.x, gridLines.y);

    // 3. Mathematical Contrast-Inversion Math
    // Instead of hardcoding dark/light colors, we look at what is already there.
    // If the base color is light, subtracting the mask darkens the grid lines.
    // If the base color is dark, we dynamically flip the mixing behavior.
    
    // Safety check: calculate the core brightness of the terminal graphics at this pixel
    float baseBrightness = dot(terminalContent.rgb, vec3(0.299, 0.587, 0.114));
    
    vec3 mixedColor;
    if (baseBrightness > 0.5) {
        // --- LIGHT MODE OVERLAY ---
        // Dynamically darkens the grid lines so they are dark gray on white backgrounds
        mixedColor = terminalContent.rgb - vec3(isGridPixel * 0.08);
    } else {
        // --- DARK MODE OVERLAY ---
        // Dynamically lightens the grid lines so they are light gray on dark backgrounds
        mixedColor = terminalContent.rgb + vec3(isGridPixel * 0.05);
    }

    // 4. Output the results safely with alpha locked to opaque
    fragColor = vec4(mixedColor, 1.0);
}
